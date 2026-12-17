import 'dart:convert';
import 'backend_sync_exception.dart';
import 'package:lopitalo/core/database/tables/sync_tables.dart';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';
import '../local_engine/journal_store.dart';
import 'backend_snapshot_store.dart';
import '../../domain/entities/backend_sync.dart';

/// File d'envoi et reprise durables, communes à tous les adaptateurs serveur.
class BackendSyncStore {
  BackendSyncStore(this.db, this.device, this.backendId);
  final AppDatabase db;
  final DeviceContext device;
  final String backendId;

  Expression<bool> _checkpoint(BackendSyncCheckpoints s) =>
      s.backendId.equals(backendId) &
      s.establishmentId.equals(device.establishmentId) &
      s.deviceId.equals(device.deviceId);

  Future<BackendSyncCheckpoint?> checkpoint() => (db.select(
    db.backendSyncCheckpoints,
  )..where(_checkpoint)).getSingleOrNull();

  /// Une acquisition conditionnelle SQL protège aussi contre un autre isolate.
  Future<bool> acquire(String owner, DateTime now) => db.transaction(() async {
    await db
        .into(db.backendSyncCheckpoints)
        .insert(
          BackendSyncCheckpointsCompanion.insert(
            backendId: backendId,
            establishmentId: device.establishmentId,
            deviceId: device.deviceId,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    final count =
        await (db.update(db.backendSyncCheckpoints)..where(
              (s) =>
                  _checkpoint(s) &
                  (s.leaseUntil.isNull() |
                      s.leaseUntil.isSmallerThanValue(now)),
            ))
            .write(
              BackendSyncCheckpointsCompanion(
                leaseOwner: Value(owner),
                leaseUntil: Value(now.add(const Duration(minutes: 2))),
              ),
            );
    return count == 1;
  });

  Future<void> release(String owner, {String? error}) async {
    await (db.update(
      db.backendSyncCheckpoints,
    )..where((s) => _checkpoint(s) & s.leaseOwner.equals(owner))).write(
      BackendSyncCheckpointsCompanion(
        leaseOwner: const Value(null),
        leaseUntil: const Value(null),
        lastError: Value(error),
      ),
    );
  }

  static const maxBatch = 100;

  /// Modifications à envoyer, dans l'ordre, sans celles de [excluding].
  Future<List<SyncOperation>> pending({
    int limit = maxBatch,
    Set<String> excluding = const {},
  }) async {
    final rows = await db
        .customSelect(
          'SELECT o.* FROM ops o WHERE o.establishment_id=? AND NOT EXISTS '
          '(SELECT 1 FROM backend_sync_receipts r WHERE r.backend_id=? AND r.operation_id=o.id) '
          '${excluding.isEmpty ? '' : 'AND o.id NOT IN (${List.filled(excluding.length, '?').join(',')}) '}'
          'ORDER BY o.hlc, o.id LIMIT ?',
          variables: [
            Variable(device.establishmentId),
            Variable(backendId),
            for (final id in excluding) Variable(id),
            Variable(limit),
          ],
          readsFrom: {db.ops, db.backendSyncReceipts},
        )
        .get();
    final batch = <SyncOperation>[];
    var bytes = 0;
    for (final row in rows) {
      final op = JournalStore.operation(db.ops.map(row.data));
      final size = utf8.encode(jsonEncode(op.toJson())).length;
      // L'enveloppe encode encore une fois le JSON : garder de la marge sous
      // la limite serveur et borner la mémoire sur les téléphones modestes.
      if (bytes + size > 120 * 1024) {
        if (batch.isNotEmpty) break;
        throw const BackendSyncException(
          'Une modification dépasse la taille permise par le serveur.',
          retryable: false,
        );
      }
      batch.add(op);
      bytes += size;
    }
    return batch;
  }

  /// Le reçu peut se trouver bien après la première page du journal copié.
  Future<SyncOperation?> enrollment() async {
    final rows =
        await (db.select(db.ops)
              ..where(
                (o) =>
                    o.targetTable.equals('devices') &
                    o.rowId.equals(device.deviceId) &
                    o.action.equals('insert') &
                    o.deviceId.equals(device.deviceId).not(),
              )
              ..limit(1))
            .get();
    return rows.isEmpty ? null : JournalStore.operation(rows.single);
  }

  Future<int> commit(
    BackendSyncRequest request,
    BackendSyncPage page,
    String owner,
    DateTime now,
  ) => db.transaction(() async {
    final state = await checkpoint();
    if (state?.leaseOwner != owner || state!.leaseUntil!.isBefore(now)) {
      throw StateError('Verrou de synchronisation expiré.');
    }
    final offered = request.operations.map((o) => o.id).toSet();
    if (!offered.containsAll(page.acknowledgedIds) ||
        (page.hasMore && page.cursor == request.cursor) ||
        page.cursor.isEmpty ||
        page.operations.length > request.limit) {
      throw StateError('Acquittement serveur incohérent.');
    }
    var count = 0;
    await _installDevices(page.devices);
    for (final snapshot in page.snapshots.where((s) => s['baseline'] == true)) {
      if (await BackendSnapshotStore(
        db,
        device.establishmentId,
      ).apply(snapshot)) {
        count++;
      }
    }
    // Le serveur a contrôlé les droits au moment de l'acceptation. Refaire ce
    // contrôle avec les droits actuels empêcherait de rejouer l'historique.
    count += await JournalStore(
      db,
      device.establishmentId,
    ).receive(page.operations, trustedServer: true);
    for (final snapshot in page.snapshots.where((s) => s['baseline'] != true)) {
      if (await BackendSnapshotStore(
        db,
        device.establishmentId,
      ).apply(snapshot)) {
        count++;
      }
    }
    final ids = {...page.acknowledgedIds, ...page.operations.map((o) => o.id)};
    for (final id in ids) {
      await db
          .into(db.backendSyncReceipts)
          .insert(
            BackendSyncReceiptsCompanion.insert(
              backendId: backendId,
              operationId: id,
              receivedAt: page.serverTime,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await (db.update(db.ops)..where(
            (o) =>
                o.id.equals(id) &
                o.establishmentId.equals(device.establishmentId),
          ))
          .write(OpsCompanion(serverReceivedAt: Value(page.serverTime)));
    }
    await db
        .into(db.localCredentials)
        .insertOnConflictUpdate(
          LocalCredentialsCompanion.insert(
            accountId: request.accountId,
            lastSyncAt: Value(now),
          ),
        );
    await (db.update(
      db.backendSyncCheckpoints,
    )..where((s) => _checkpoint(s) & s.leaseOwner.equals(owner))).write(
      BackendSyncCheckpointsCompanion(
        cursor: Value(page.cursor),
        lastSuccessAt: Value(now),
        lastError: const Value(null),
        leaseUntil: Value(now.add(const Duration(minutes: 2))),
      ),
    );
    await db
        .into(db.syncPeers)
        .insertOnConflictUpdate(
          SyncPeersCompanion.insert(
            peerDeviceId: 'server:$backendId',
            lastExchangeAt: now,
            transport: 'server',
            sentCount: Value(page.acknowledgedIds.length),
            receivedCount: Value(count),
          ),
        );
    return count;
  });

  Future<void> _installDevices(List<Map<String, Object?>> devices) async {
    const allowed = {
      'id',
      'establishment_id',
      'account_id',
      'public_key',
      'platform',
      'label',
      'enrolled_at',
      'enrolled_by',
      'revoked_at',
      'revoked_by',
      'created_at',
      'created_by',
      'updated_at',
      'updated_by',
      'device_id',
      'deleted_at',
    };
    for (final source in devices) {
      if (source['establishment_id'] != device.establishmentId ||
          !allowed.containsAll(source.keys)) {
        throw StateError('Registre d’appareils invalide.');
      }
      final existing = await (db.select(
        db.devices,
      )..where((d) => d.id.equals(source['id']! as String))).getSingleOrNull();
      if (existing != null) {
        if (existing.establishmentId != device.establishmentId ||
            existing.publicKey != source['public_key'] ||
            existing.accountId != source['account_id']) {
          throw StateError('Identité d’appareil modifiée.');
        }
        // Les opérations portent les autres changements du registre.
        continue;
      }
      final row = <String, Object?>{};
      for (final c in db.devices.$columns) {
        if (!source.containsKey(c.name)) continue;
        var value = source[c.name];
        if (c.type == DriftSqlType.dateTime && value is String) {
          value = DateTime.parse(value);
        }
        row[c.name] = db.typeMapping.mapToSqlVariable(value);
      }
      await db.customInsert(
        'INSERT INTO devices (${row.keys.map((c) => '"$c"').join(',')}) '
        'VALUES (${List.filled(row.length, '?').join(',')})',
        variables: [for (final v in row.values) Variable(v)],
        updates: {db.devices},
      );
    }
  }
}
