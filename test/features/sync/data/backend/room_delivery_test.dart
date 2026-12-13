import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';
import 'package:lopitalo/features/sync/data/repositories/backend_sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/entities/backend_sync.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_backend.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_local_datasource.dart';
import '../local_engine/sync_test_stack.dart';

/// Journal serveur paginé, sans raccourci par échange P2P après la modification.
class JournalBackend implements SyncBackend {
  @override
  String get id => 'test-room-server';
  @override
  bool get configured => true;
  final log = <SyncOperation>[];
  @override
  Future<BackendSyncPage> exchange(BackendSyncRequest r) async {
    for (final op in r.operations) {
      if (!log.any((o) => o.id == op.id)) log.add(op);
    }
    final from = int.parse(r.cursor ?? '0');
    final tenantLog = log
        .where((o) => o.establishmentId == r.establishmentId)
        .toList();
    final page = tenantLog.skip(from).take(r.limit).toList();
    return BackendSyncPage(
      acknowledgedIds: r.operations.map((o) => o.id).toSet(),
      operations: page,
      cursor: '${from + page.length}',
      hasMore: from + page.length < tenantLog.length,
      serverTime: DateTime.now().toUtc(),
    );
  }
}

void main() {
  test(
    'modification de chambre : écriture locale, envoi, réception et relecture sur un autre appareil',
    () async {
      final a = await SyncTestStack.owner();
      final b = await SyncTestStack.fresh();
      try {
        await b.join(a);
        await a.engine.stop();
        await b.engine.stop();
        final room =
            (await a.t.manager.db.select(a.t.manager.db.rooms).get()).first;
        final beds = await a.t.manager.db.select(a.t.manager.db.beds).get();
        final backend = JournalBackend();
        BackendSyncRepositoryImpl repository(SyncTestStack s) =>
            BackendSyncRepositoryImpl(
              manager: s.t.manager,
              context: s.t.context,
              backend: backend,
              clinical: s.clinical,
              writer: s.t.writer,
            );
        final source = WardLocalDataSource(
          manager: a.t.manager,
          writer: a.t.writer,
          reader: ClinicalReader(a.t.manager, a.clinical, a.current),
          context: a.clinical,
        );
        await source.updateRoom(
          room.id,
          'Chambre fictive modifiée',
          'F',
          beds.where((e) => e.roomId == room.id).map((e) => e.label).toList(),
        );
        expect((await repository(a).synchronize()).isRight(), true);
        expect(
          backend.log.any(
            (o) =>
                o.table == 'rooms' &&
                o.rowId == room.id &&
                o.changes['name'] == 'Chambre fictive modifiée',
          ),
          true,
        );
        final updated = b.clinical.changes.firstWhere(
          (e) => e == ClinicalChange.data,
        );
        final result = await repository(b).synchronize();
        await updated;
        expect(result.fold((_) => 0, (r) => r.received), greaterThan(0));
        final copy = (await b.t.manager.db.select(b.t.manager.db.rooms).get())
            .singleWhere((r) => r.id == room.id);
        expect(copy.name, 'Chambre fictive modifiée');
        expect(copy.prefix, 'F');
        final other = await SyncTestStack.owner();
        try {
          expect((await repository(other).synchronize()).isRight(), true);
          final rooms = await other.t.manager.db
              .select(other.t.manager.db.rooms)
              .get();
          expect(rooms.any((r) => r.id == room.id), false);
          expect(rooms.any((r) => r.name == 'Chambre fictive modifiée'), false);
        } finally {
          await other.dispose();
        }
      } finally {
        await b.dispose();
        await a.dispose();
      }
    },
  );
}
