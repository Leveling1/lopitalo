import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../security/device_keys.dart';
import '../sync/hlc.dart';
import '../sync/sync_operation.dart';
import 'app_database.dart';
import 'database_manager.dart';
import 'device_context.dart';

/// Toutes les écritures des tables synchronisées passent par ici.
///
/// Chaque écriture, dans une même transaction :
/// 1. écrit la ligne, avec l'établissement, l'appareil et l'horloge HLC ;
/// 2. note l'horloge de chaque champ (fusion champ par champ) ;
/// 3. ajoute au journal `ops` une modification **signée** par l'appareil.
///
/// L'établissement vient toujours du [DeviceContext], jamais de l'appelant :
/// on ne peut pas écrire dans un autre établissement.
class LocalWriter {
  LocalWriter(
    this._manager,
    this._keys,
    this._context, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final DeviceKeys _keys;
  final DeviceContextHolder _context;
  final DateTime Function() _now;

  static const _uuid = Uuid();
  HlcClock? _clock;

  /// Colonnes remplies par le writer, jamais par l'appelant.
  static const metaColumns = {
    'establishment_id',
    'created_at',
    'created_by',
    'updated_at',
    'updated_by',
    'device_id',
    'deleted_at',
  };

  AppDatabase get _db => _manager.db;

  /// Nouvel identifiant (UUID v7 : triable par date de création).
  static String newId() => _uuid.v7();

  Future<T> transaction<T>(Future<T> Function() action) =>
      _db.transaction(action);

  /// Ajoute une ligne. Renvoie son identifiant.
  Future<String> insert(
    String table,
    Map<String, Object?> values, {
    String? id,
  }) async {
    final info = _table(table);
    _checkColumns(info, values.keys, allowId: false);
    final context = _context.value;
    final rowId = id ?? newId();
    final hlc = await _nextHlc();
    final changes = <String, Object?>{
      ..._sql(values),
      'created_at': _sqlValue(_now().toUtc()),
      'created_by': context.accountId,
    };
    final row = <String, Object?>{
      'id': rowId,
      'establishment_id': context.establishmentId,
      ...changes,
      'updated_at': hlc.toString(),
      'updated_by': context.accountId,
      'device_id': context.deviceId,
    };
    await transaction(() async {
      final columns = row.keys.toList();
      await _db.customInsert(
        'INSERT INTO "$table" (${columns.map(_quote).join(', ')}) '
        'VALUES (${List.filled(columns.length, '?').join(', ')})',
        variables: [for (final c in columns) Variable(row[c])],
        updates: {info},
      );
      await _record(table, rowId, SyncOperation.actionInsert, changes, hlc);
    });
    return rowId;
  }

  /// Modifie des champs d'une ligne existante.
  Future<void> update(
    String table,
    String id,
    Map<String, Object?> changes,
  ) async {
    if (changes.isEmpty) return;
    if (AppDatabase.appendOnlyTables.contains(table)) {
      throw StateError('Table en ajout seul : $table');
    }
    final info = _table(table);
    _checkColumns(info, changes.keys, allowId: false);
    await _apply(table, id, SyncOperation.actionUpdate, _sql(changes));
  }

  /// Suppression logique : la ligne reste, avec `deleted_at`.
  Future<void> delete(String table, String id) async {
    if (AppDatabase.appendOnlyTables.contains(table)) {
      throw StateError('Table en ajout seul : $table');
    }
    _table(table);
    await _apply(table, id, SyncOperation.actionDelete, {
      'deleted_at': _sqlValue(_now().toUtc()),
    });
  }

  /// Réactive une ligne supprimée sans changer son identité ni ses clés uniques.
  Future<void> restore(String table, String id) async {
    if (AppDatabase.appendOnlyTables.contains(table)) {
      throw StateError('Table en ajout seul : $table');
    }
    _table(table);
    await _apply(table, id, SyncOperation.actionUpdate, {'deleted_at': null});
  }

  Future<void> _apply(
    String table,
    String id,
    String action,
    Map<String, Object?> changes,
  ) async {
    final context = _context.value;
    final hlc = await _nextHlc();
    final row = {
      ...changes,
      'updated_at': hlc.toString(),
      'updated_by': context.accountId,
      'device_id': context.deviceId,
    };
    await transaction(() async {
      final columns = row.keys.toList();
      final updated = await _db.customUpdate(
        'UPDATE "$table" SET ${columns.map((c) => '${_quote(c)} = ?').join(', ')} '
        'WHERE id = ? AND establishment_id = ?',
        variables: [
          for (final c in columns) Variable(row[c]),
          Variable(id),
          Variable(context.establishmentId),
        ],
        updates: {_table(table)},
        updateKind: UpdateKind.update,
      );
      if (updated == 0) {
        throw StateError('Ligne introuvable : $table/$id');
      }
      await _record(table, id, action, changes, hlc);
    });
  }

  Future<void> _record(
    String table,
    String rowId,
    String action,
    Map<String, Object?> changes,
    Hlc hlc,
  ) async {
    final context = _context.value;
    for (final field in changes.keys) {
      await _db
          .into(_db.fieldVersions)
          .insertOnConflictUpdate(
            FieldVersionsCompanion.insert(
              targetTable: table,
              rowId: rowId,
              field: field,
              hlc: hlc.toString(),
            ),
          );
    }
    final opId = newId();
    final changesJson = SyncOperation.encodeChanges(changes);
    final signature = await _keys.sign(
      SyncOperation.signedBytes(
        id: opId,
        establishmentId: context.establishmentId,
        hlc: hlc.toString(),
        deviceId: context.deviceId,
        accountId: context.accountId,
        table: table,
        rowId: rowId,
        action: action,
        changesJson: changesJson,
        schemaVersion: AppDatabase.currentSchemaVersion,
      ),
    );
    await _db
        .into(_db.ops)
        .insert(
          OpsCompanion.insert(
            id: opId,
            establishmentId: context.establishmentId,
            hlc: hlc.toString(),
            deviceId: context.deviceId,
            accountId: Value(context.accountId),
            targetTable: table,
            rowId: rowId,
            action: action,
            changesJson: changesJson,
            schemaVersion: AppDatabase.currentSchemaVersion,
            signature: signature,
          ),
        );
    await _db
        .into(_db.syncState)
        .insertOnConflictUpdate(
          SyncStateCompanion.insert(
            originDeviceId: context.deviceId,
            lastHlc: hlc.toString(),
          ),
        );
  }

  /// Horloge de l'appareil, reprise du dernier horodatage du journal.
  Future<HlcClock> clock() async {
    final existing = _clock;
    final deviceId = _context.value.deviceId;
    if (existing != null && existing.node == deviceId) return existing;
    final last = await _db
        .customSelect('SELECT MAX(hlc) AS hlc FROM ops')
        .getSingleOrNull();
    final value = last?.data['hlc'] as String?;
    return _clock = HlcClock(
      deviceId,
      last: value == null ? null : Hlc.parse(value),
    );
  }

  /// Oublie l'horloge (changement d'appareil ou de base).
  void reset() => _clock = null;

  Future<Hlc> _nextHlc() async => (await clock()).next();

  /// Trace d'ouverture d'un dossier (docs/securite.md §11.2).
  ///
  /// Ajout seul, sans colonnes de modification : la ligne est signée par
  /// l'appareil, puis ajoutée au journal pour être synchronisée.
  Future<String> logAccess({
    required String patientId,
    required String context,
    String? admissionId,
    String? visitId,
  }) async {
    final device = _context.value;
    final accountId = device.accountId;
    if (accountId == null) throw StateError('Aucun compte connecté.');
    final rowId = newId();
    final changes = <String, Object?>{
      'establishment_id': device.establishmentId,
      'patient_id': patientId,
      'visit_id': visitId,
      'admission_id': admissionId,
      'account_id': accountId,
      'device_id': device.deviceId,
      'opened_at': _sqlValue(_now().toUtc()),
      'context': context,
    };
    changes['signature'] = await _keys.sign(
      SyncOperation.signedBytes(
        id: rowId,
        establishmentId: device.establishmentId,
        hlc: '',
        deviceId: device.deviceId,
        accountId: accountId,
        table: 'record_access_logs',
        rowId: rowId,
        action: SyncOperation.actionInsert,
        changesJson: SyncOperation.encodeChanges(changes),
        schemaVersion: AppDatabase.currentSchemaVersion,
      ),
    );
    final hlc = await _nextHlc();
    await transaction(() async {
      final row = {'id': rowId, ...changes};
      final columns = row.keys.toList();
      await _db.customInsert(
        'INSERT INTO record_access_logs (${columns.map(_quote).join(', ')}) '
        'VALUES (${List.filled(columns.length, '?').join(', ')})',
        variables: [for (final c in columns) Variable(row[c])],
        updates: {_db.recordAccessLogs},
      );
      await _record(
        'record_access_logs',
        rowId,
        SyncOperation.actionInsert,
        changes,
        hlc,
      );
    });
    return rowId;
  }

  TableInfo<Table, dynamic> _table(String name) {
    if (AppDatabase.localOnlyTables.contains(name) ||
        name == 'ops' ||
        name == 'record_access_logs') {
      throw ArgumentError.value(name, 'table', 'Table non synchronisée ici');
    }
    return _db.allTables.firstWhere(
      (t) => t.actualTableName == name,
      orElse: () => throw ArgumentError.value(name, 'table', 'Table inconnue'),
    );
  }

  static void _checkColumns(
    TableInfo<Table, dynamic> info,
    Iterable<String> columns, {
    required bool allowId,
  }) {
    final known = {for (final c in info.$columns) c.name};
    for (final column in columns) {
      if (!known.contains(column)) {
        throw ArgumentError.value(column, 'column', 'Colonne inconnue');
      }
      if (metaColumns.contains(column) || (!allowId && column == 'id')) {
        throw ArgumentError.value(column, 'column', 'Colonne réservée');
      }
    }
  }

  Map<String, Object?> _sql(Map<String, Object?> values) => {
    for (final entry in values.entries) entry.key: _sqlValue(entry.value),
  };

  Object? _sqlValue(Object? value) {
    if (value is DateTime) value = value.toUtc();
    return _db.typeMapping.mapToSqlVariable(value);
  }

  static String _quote(String column) => '"$column"';
}
