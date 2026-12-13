import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/sync/hlc.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';
import '../../../domain/entities/sync_conflict.dart';
import '../../../domain/entities/sync_data.dart';
import '../../local_engine/journal_store.dart';
import '../../local_engine/operation_verifier.dart';

/// Revue clinique : les secrets, identités d'appareils et ajouts seuls sont exclus.
class SyncConflictStore {
  SyncConflictStore(this.db, this.context);
  final AppDatabase db;
  final DeviceContextHolder context;
  static const tables = {
    'patients',
    'visits',
    'admissions',
    'diagnoses',
    'medical_history',
    'allergies',
    'custom_field_values',
  };
  static const excluded = {
    'created_at',
    'created_by',
    'deleted_at',
    'provisional_number',
    'file_number',
    'file_number_assigned_at',
    'merged_into_id',
  };
  static const reviewPrefix = '__sync_review__:';

  Future<List<SyncConflict>> read() async {
    final versions = await db.select(db.fieldVersions).get();
    final ops =
        await (db.select(db.ops)
              ..where(
                (o) =>
                    o.establishmentId.equals(context.value.establishmentId) &
                    o.action.equals('update'),
              )
              ..orderBy([(o) => OrderingTerm.desc(o.hlc)]))
            .get();
    final grouped = <(String, String, String), List<OpRow>>{};
    final changes = <String, Map<String, dynamic>>{};
    for (final op in ops) {
      if (!tables.contains(op.targetTable)) continue;
      final values = jsonDecode(op.changesJson) as Map<String, dynamic>;
      changes[op.id] = values;
      for (final field in values.keys) {
        if (excluded.contains(field)) continue;
        grouped
            .putIfAbsent((op.targetTable, op.rowId, field), () => [])
            .add(op);
      }
    }
    final clocks = {
      for (final v in versions) (v.targetTable, v.rowId, v.field): v.hlc,
    };
    final result = <SyncConflict>[];
    for (final entry in grouped.entries) {
      final (table, row, field) = entry.key;
      final clock = clocks[entry.key];
      if (clock == null) continue;
      final candidates = entry.value;
      if (candidates.first.hlc != clock) continue;
      final reviewed = clocks[(table, row, '$reviewPrefix$field')];
      if (reviewed != null &&
          Hlc.parse(clock).compareTo(Hlc.parse(reviewed)) <= 0) {
        continue;
      }
      // Une revue locale acquitte les versions déjà vues, sans effacer le journal.
      final latest = <String, OpRow>{};
      for (final op in candidates) {
        if (reviewed != null &&
            Hlc.parse(op.hlc).compareTo(Hlc.parse(reviewed)) < 0) {
          continue;
        }
        latest.putIfAbsent(op.deviceId, () => op);
      }
      if (latest.length < 2) continue;
      final winner = latest.values.first;
      final others = latest.values.where(
        (o) =>
            jsonEncode(changes[o.id]![field]) !=
            jsonEncode(changes[winner.id]![field]),
      );
      if (others.isEmpty) continue;
      final pair = [winner, others.first];
      try {
        await authorize(winner, field, changes[winner.id]![field]);
      } on StateError {
        continue;
      }
      final alive = await db
          .customSelect(
            'SELECT * FROM "$table" WHERE id=? AND establishment_id=? AND deleted_at IS NULL',
            variables: [Variable(row), Variable(context.value.establishmentId)],
          )
          .getSingleOrNull();
      if (alive == null) continue;
      final patientId = table == 'patients' ? row : alive.data['patient_id'];
      final patient = patientId == null
          ? null
          : await (db.select(db.patients)..where(
                  (p) =>
                      p.id.equals(patientId as String) &
                      p.establishmentId.equals(context.value.establishmentId),
                ))
                .getSingleOrNull();
      const fields = {
        'phone': 'Téléphone',
        'planned_discharge_at': 'Sortie prévue',
        'priority_level_id': 'Priorité',
        'first_name': 'Prénom',
        'last_name': 'Nom',
        'birth_date': 'Date de naissance',
        'reason': 'Motif',
        'complaints': 'Plaintes',
      };
      final subject =
          '${patient == null ? row : "${patient.lastName} ${patient.firstName} · ${patient.fileNumber ?? '${patient.provisionalNumber} · provisoire'}"} · ${fields[field] ?? field}';
      result.add(
        SyncConflict(
          subject: subject,
          table: table,
          rowId: row,
          field: field,
          winnerHlc: clock,
          operationIds: pair.map((o) => o.id).toList(),
          versions: [
            for (final op in pair)
              ConflictVersion(
                op.deviceId == context.value.deviceId
                    ? 'Sur ce téléphone'
                    : 'Appareil ${op.deviceId}',
                displayValue(field, changes[op.id]![field]),
                '${op.accountId ?? "Auteur inconnu"} · ${ClinicalFormat.dateTime(DateTime.fromMillisecondsSinceEpoch(Hlc.parse(op.hlc).millis))}',
              ),
          ],
        ),
      );
    }
    return result;
  }

  String displayValue(String field, Object? value) {
    if (value == null) return 'Non renseigné';
    if ((field.endsWith('_at') || field == 'birth_date') && value is int) {
      return ClinicalFormat.dateTime(
        DateTime.fromMillisecondsSinceEpoch(value * 1000),
      );
    }
    return value.toString();
  }

  Future<void> authorize(OpRow source, String field, Object? value) async {
    final own = context.value;
    await OperationVerifier(db, own.establishmentId).device(own.deviceId);
    await AccountDirectoryAdapter(db).authorize(
      SyncOperation(
        id: source.id,
        establishmentId: own.establishmentId,
        hlc: source.hlc,
        deviceId: own.deviceId,
        accountId: own.accountId,
        table: source.targetTable,
        rowId: source.rowId,
        action: 'update',
        changes: {field: value},
        schemaVersion: source.schemaVersion,
        signature: '',
      ),
      OperationVerifier.permissions[source.targetTable]!,
    );
  }

  Future<void> resolve(ResolveSyncConflictParams params, LocalWriter writer) =>
      writer.transaction(() async {
        if (params.index < 0 ||
            params.index >= params.conflict.operationIds.length) {
          throw StateError('Version invalide.');
        }
        final active = await read();
        if (!active.contains(params.conflict)) {
          throw StateError('Les versions ont changé. Relisez le conflit.');
        }
        final op =
            await (db.select(db.ops)..where(
                  (o) =>
                      o.id.equals(params.conflict.operationIds[params.index]),
                ))
                .getSingle();
        final selected = JournalStore.operation(
          op,
        ).changes[params.conflict.field];
        final source = JournalStore.operation(op);
        await authorize(op, params.conflict.field, selected);
        final clock = await writer.clock();
        clock.receive(Hlc.parse(params.conflict.winnerHlc));
        await writer.update(source.table, source.rowId, {
          params.conflict.field: selected,
        });
        final version =
            await (db.select(db.fieldVersions)..where(
                  (v) =>
                      v.targetTable.equals(source.table) &
                      v.rowId.equals(source.rowId) &
                      v.field.equals(params.conflict.field),
                ))
                .getSingle();
        await db
            .into(db.fieldVersions)
            .insertOnConflictUpdate(
              FieldVersionsCompanion.insert(
                targetTable: source.table,
                rowId: source.rowId,
                field: '$reviewPrefix${params.conflict.field}',
                hlc: version.hlc,
              ),
            );
      });
}
