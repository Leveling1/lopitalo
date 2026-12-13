import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/sync/data/repositories/local_sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/repositories/local_sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';
import 'package:lopitalo/features/sync/domain/usecases/resolve_sync_conflict.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_local_sync.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';
import '../../data/local_engine/sync_test_stack.dart';

void main() {
  late SyncTestStack a;
  late SyncTestStack b;
  late SyncBloc bloc;
  setUp(() async {
    a = await SyncTestStack.owner();
    b = await SyncTestStack.fresh();
    final repository = a.repository;
    bloc = SyncBloc(
      GetSyncData(repository),
      resolveConflict: ResolveSyncConflict(repository),
      watchActivity: WatchSyncActivity(repository),
      runLocal: RunLocalSync(LocalSyncRepositoryImpl(a.engine)),
    );
  });
  tearDown(() async {
    await bloc.close();
    await b.dispose();
    await a.dispose();
  });

  Future<void> load() async {
    bloc.add(const SyncRequested());
    await bloc.stream.firstWhere((s) => s.status == LoadStatus.success);
  }

  test(
    'actualise SQLite sans événement manuel et ferme les abonnements',
    () async {
      await load();
      final count = bloc.state.data!.pendingCount;
      await a.patient();
      await bloc.stream
          .firstWhere((s) => s.data?.pendingCount == count + 1)
          .timeout(const Duration(seconds: 5));
      expect(bloc.state.data!.devices, isNotEmpty);
    },
  );

  test(
    'sélectionne et écrit réellement une résolution puis recharge',
    () async {
      final id = await a.patient();
      await b.join(a);
      await a.t.writer.update('patients', id, {'phone': '111-fictif'});
      await b.t.writer.update('patients', id, {'phone': '222-fictif'});
      await a.engine.exchange((await b.transport.endpoints()).first);
      await load();
      final conflict = bloc.state.data!.conflicts.single;
      bloc.add(const ConflictVersionSelected(1));
      await bloc.stream.firstWhere((s) => s.selectedVersion == 1);
      bloc.add(const SyncConflictResolved());
      await bloc.stream
          .firstWhere((s) => s.data!.conflicts.isEmpty)
          .timeout(const Duration(seconds: 5));
      expect(
        (await a.t.manager.db.select(a.t.manager.db.patients).getSingle())
            .phone,
        conflict.versions[1].value,
      );
      expect(bloc.state.message, 'Choix enregistré et signé.');
    },
  );

  test(
    'le scan distingue enrôlement et QR de secours puis réinitialise son état',
    () async {
      await b.join(a);
      final codes = await b.engine.exportQr();
      for (final code in codes) {
        bloc.add(LocalSyncRequested(LocalSyncAction.importQr, value: code));
        await bloc.stream.firstWhere((s) => !s.busy);
      }
      expect(bloc.state.complete, true);
      expect(bloc.state.enrolled, false);
      bloc.add(const SyncScanOpened());
      await bloc.stream.firstWhere((s) => !s.complete);
      expect(bloc.state.message, isEmpty);
    },
  );

  test('échange Wi-Fi avec un pair découvert et rend le bilan', () async {
    await b.join(a);
    final id = await b.patient();
    a.transport.controller.add((await b.transport.endpoints()).first);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    bloc.add(const LocalSyncRequested(LocalSyncAction.exchange));
    await bloc.stream
        .firstWhere((s) => s.complete)
        .timeout(const Duration(seconds: 5));
    expect(bloc.state.message, contains('échange terminé'));
    expect(
      (await a.t.manager.db.select(a.t.manager.db.patients).get()).single.id,
      id,
    );
  });
}
