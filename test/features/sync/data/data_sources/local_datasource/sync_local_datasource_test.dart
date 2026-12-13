import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/features/sync/data/local_engine/journal_store.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_conflict.dart';
import '../../local_engine/sync_test_stack.dart';

void main() {
  late SyncTestStack a;
  late SyncTestStack b;
  setUp(() async {
    a = await SyncTestStack.owner();
    b = await SyncTestStack.fresh();
  });
  tearDown(() async {
    await b.dispose();
    await a.dispose();
  });

  test(
    'compte uniquement le journal non acquitté par le serveur, même après P2P',
    () async {
      await b.join(a);
      final before = await a.datasource.readSyncData();
      final id = await a.patient();
      final pending = await a.datasource.readSyncData();
      expect(pending.pendingCount, before.pendingCount + 1);
      await a.engine.exchange((await b.transport.endpoints()).first);
      final exchanged = await a.datasource.readSyncData();
      expect(exchanged.pendingCount, pending.pendingCount);
      final peer = exchanged.devices.singleWhere(
        (d) => d.status != 'Cet appareil',
      );
      expect(peer.lastExchange, isNot('Jamais'));
      expect(peer.pending, 'Inconnu');
      expect(
        (await b.datasource.readSyncData()).devices.any(
          (d) => d.status == 'Journal reçu',
        ),
        true,
      );
      final db = a.t.manager.db;
      final acknowledged = await (db.select(
        db.ops,
      )..where((o) => o.rowId.equals(id))).getSingle();
      await db
          .into(db.backendSyncReceipts)
          .insert(
            BackendSyncReceiptsCompanion.insert(
              backendId: 'supabase',
              operationId: acknowledged.id,
              receivedAt: DateTime.now(),
            ),
          );
      expect(
        (await a.datasource.readSyncData()).pendingCount,
        before.pendingCount,
      );
    },
  );

  test(
    'observe les échanges sans nouvelle opération et les modifications locales',
    () async {
      var events = 0;
      final ready = Completer<void>();
      final sub = a.datasource.watch().listen((event) {
        events++;
        if (!ready.isCompleted) ready.complete();
      });
      await ready.future;
      await a.patient();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final count = events;
      final db = a.t.manager.db;
      await db
          .into(db.syncPeers)
          .insert(
            SyncPeersCompanion.insert(
              peerDeviceId: a.t.context.value.deviceId,
              lastExchangeAt: DateTime.now(),
              transport: 'lan',
            ),
          );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(events, greaterThan(count));
      await sub.cancel();
    },
  );

  test(
    'deux valeurs différentes, choix signé et journal conservé, puis nouveau conflit',
    () async {
      final id = await a.patient();
      await b.join(a);
      await a.t.writer.update('patients', id, {'phone': '111-fictif'});
      await b.t.writer.update('patients', id, {'phone': '222-fictif'});
      await a.engine.exchange((await b.transport.endpoints()).first);
      final data = await a.datasource.readSyncData();
      final conflict = data.conflicts.single;
      expect(conflict.field, 'phone');
      expect(conflict.versions.map((v) => v.value).toSet(), {
        '111-fictif',
        '222-fictif',
      });
      final db = a.t.manager.db;
      final before = await db.select(db.ops).get();
      await a.datasource.resolve(ResolveSyncConflictParams(conflict, 1));
      final after = await db.select(db.ops).get();
      expect(after.length, before.length + 1);
      final op = after.singleWhere((o) => !before.any((p) => p.id == o.id));
      expect(op.accountId, a.t.context.value.accountId);
      expect(op.deviceId, a.t.context.value.deviceId);
      expect(
        await DeviceKeys.verify(
          JournalStore.operation(op).bytesToSign,
          signatureB64: op.signature,
          publicKeyB64: await a.t.keys.publicKey(),
        ),
        true,
      );
      expect(
        (await db.select(db.patients).getSingle()).phone,
        conflict.versions[1].value,
      );
      expect((await a.datasource.readSyncData()).conflicts, isEmpty);
      // Le choix réel circule comme toute autre opération.
      await b.engine.exchange((await a.transport.endpoints()).first);
      expect(
        (await b.t.manager.db.select(b.t.manager.db.patients).getSingle())
            .phone,
        conflict.versions[1].value,
      );
      await b.t.writer.update('patients', id, {'phone': '333-fictif'});
      await a.engine.exchange((await b.transport.endpoints()).first);
      expect((await a.datasource.readSyncData()).conflicts, hasLength(1));
    },
  );

  test('refuse un choix périmé ou un compte déconnecté sans écrire', () async {
    final id = await a.patient();
    await b.join(a);
    await a.t.writer.update('patients', id, {'phone': '111-fictif'});
    await b.t.writer.update('patients', id, {'phone': '222-fictif'});
    await a.engine.exchange((await b.transport.endpoints()).first);
    final conflict = (await a.datasource.readSyncData()).conflicts.single;
    await a.t.writer.update('patients', id, {'phone': '444-fictif'});
    final before =
        (await a.t.manager.db.select(a.t.manager.db.ops).get()).length;
    expect(
      (await a.repository.resolve(
        ResolveSyncConflictParams(conflict, 0),
      )).isLeft(),
      true,
    );
    final current = (await a.datasource.readSyncData()).conflicts.single;
    a.t.context.value = a.t.context.value.withAccount(null);
    expect(
      (await a.repository.resolve(
        ResolveSyncConflictParams(current, 0),
      )).isLeft(),
      true,
    );
    expect(
      (await a.t.manager.db.select(a.t.manager.db.ops).get()).length,
      before,
    );
    expect((await a.datasource.readSyncData()).conflicts, isEmpty);
  });

  test(
    'un seul appareil ou des valeurs identiques ne demandent aucun choix',
    () async {
      final id = await a.patient();
      await a.t.writer.update('patients', id, {'phone': '111-fictif'});
      await a.t.writer.update('patients', id, {'phone': '222-fictif'});
      expect((await a.datasource.readSyncData()).conflicts, isEmpty);
      await b.join(a);
      await b.t.writer.update('patients', id, {'phone': '222-fictif'});
      await a.engine.exchange((await b.transport.endpoints()).first);
      expect((await a.datasource.readSyncData()).conflicts, isEmpty);
    },
  );
}
