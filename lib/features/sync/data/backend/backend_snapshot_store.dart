import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/sync/hlc.dart';
import '../local_engine/operation_verifier.dart';

/// Copie d'amorçage authentifiée : préserve les champs locaux plus récents.
class BackendSnapshotStore {
  BackendSnapshotStore(this.db, this.establishmentId);
  final AppDatabase db;
  final String establishmentId;

  Future<bool> apply(Map<String, Object?> snapshot) async {
    final name = snapshot['table']! as String;
    if (!OperationVerifier.permissions.containsKey(name)) {
      throw StateError('Table interdite.');
    }
    final source = Map<String, Object?>.from(snapshot['row']! as Map);
    if (source['establishment_id'] != establishmentId) {
      throw StateError('Copie d’un autre établissement.');
    }
    final id = source['id']! as String;
    final info = db.allTables.firstWhere((t) => t.actualTableName == name);
    final old = await db
        .customSelect(
          'SELECT * FROM "$name" WHERE id=?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (old != null && old.data['establishment_id'] != establishmentId) {
      throw StateError('Identifiant étranger.');
    }
    final stamp = source['updated_at'] as String?;
    final clock = stamp == null || stamp.startsWith('bootstrap:')
        ? const Hlc(0, 0, 'server').toString()
        : Hlc.parse(stamp).toString();
    final row = <String, Object?>{};
    for (final c in info.$columns) {
      if (!source.containsKey(c.name)) continue;
      if (old != null && {'id', 'establishment_id'}.contains(c.name)) continue;
      if (name == 'accounts' &&
          {
            'password_hash',
            'activation_code_hash',
            'activation_expires_at',
            'auth_provider_id',
          }.contains(c.name)) {
        continue;
      }
      if (old != null &&
          !(name == 'patients' &&
              {'file_number', 'file_number_assigned_at'}.contains(c.name) &&
              source[c.name] != null)) {
        final version =
            await (db.select(db.fieldVersions)..where(
                  (v) =>
                      v.targetTable.equals(name) &
                      v.rowId.equals(id) &
                      v.field.equals(c.name),
                ))
                .getSingleOrNull();
        final fallback = old.data['updated_at'] as String?;
        final previous =
            version?.hlc ??
            (fallback != null && !fallback.startsWith('bootstrap:')
                ? fallback
                : null);
        if (previous != null &&
            Hlc.parse(previous).compareTo(Hlc.parse(clock)) >= 0) {
          continue;
        }
      }
      var value = source[c.name];
      if (c.name == 'updated_at') value = clock;
      if (name == 'beds' && c.name == 'status') {
        value = switch (value) {
          'available' || 'occupied' => 'in_service',
          'blocked' => 'out_of_service',
          _ => value,
        };
      }
      if (c.name == 'first_name' &&
          (name == 'patients' || name == 'accounts')) {
        value ??= '';
      }
      if (name == 'diagnoses' && c.name == 'certainty') value ??= 'suspected';
      if (name == 'diagnoses' && c.name == 'diagnosed_at') {
        value ??= source['created_at'];
      }
      if (value == null && !c.$nullable && c.defaultValue != null) continue;
      if (c.type == DriftSqlType.dateTime && value is String) {
        value = DateTime.parse(value).toUtc();
      }
      if (c.type == DriftSqlType.string && value != null && value is! String) {
        value = jsonEncode(value);
      }
      row[c.name] = db.typeMapping.mapToSqlVariable(value);
      if (!{'id', 'establishment_id', 'updated_at'}.contains(c.name)) {
        await db
            .into(db.fieldVersions)
            .insertOnConflictUpdate(
              FieldVersionsCompanion.insert(
                targetTable: name,
                rowId: id,
                field: c.name,
                hlc: clock,
              ),
            );
      }
    }
    if (row.isEmpty) return false;
    if (old == null) {
      await db.customInsert(
        'INSERT INTO "$name" (${row.keys.map((c) => '"$c"').join(',')}) '
        'VALUES (${List.filled(row.length, '?').join(',')})',
        variables: [for (final v in row.values) Variable(v)],
        updates: {info},
      );
    } else {
      await db.customUpdate(
        'UPDATE "$name" SET ${row.keys.map((c) => '"$c"=?').join(',')} WHERE id=?',
        variables: [for (final v in row.values) Variable(v), Variable(id)],
        updates: {info},
      );
    }
    return true;
  }
}
