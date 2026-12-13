import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../data/local_engine/sync_test_stack.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_repository.dart';
import 'package:lopitalo/features/sync/domain/repositories/local_sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_local_sync.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';
import '../../domain/usecases/run_local_sync_test.dart' show RecordingLocalSync;

class _Data implements SyncRepository {
  @override
  Future<Either<Failure, SyncData>> getSyncData() async => Right(sample);
}

late SyncData sample;
void main() {
  late SyncTestStack stack;
  setUp(() async {
    stack = await SyncTestStack.owner();
    sample = await stack.datasource.readSyncData();
  });
  tearDown(() async {
    await stack.dispose();
  });
  test(
    'fait défiler les QR automatiquement et libère le timer à la fermeture',
    () async {
      final repository = RecordingLocalSync();
      final bloc = SyncBloc(
        GetSyncData(_Data()),
        runLocal: RunLocalSync(repository),
      );
      bloc.add(const LocalSyncRequested(LocalSyncAction.exportQr));
      await bloc.stream.firstWhere((s) => s.codes.length == 2);
      expect(bloc.state.qrIndex, 0);
      await bloc.stream
          .firstWhere((s) => s.qrIndex == 1)
          .timeout(const Duration(seconds: 4));
      expect(
        repository.calls.where((c) => c.action == LocalSyncAction.nextQr),
        isEmpty,
      );
      await bloc.close();
      expect(repository.calls.last.action, LocalSyncAction.stop);
    },
  );
  test('ouvrir le scanner réinitialise les fragments QR précédents', () async {
    final repository = RecordingLocalSync();
    final bloc = SyncBloc(
      GetSyncData(_Data()),
      runLocal: RunLocalSync(repository),
    );
    bloc.add(const SyncScanOpened());
    await Future<void>.delayed(Duration.zero);
    expect(repository.calls.single.action, LocalSyncAction.resetScan);
    await bloc.close();
  });
  test('affiche un Failure sans exposer d’exception du moteur', () async {
    final repository = RecordingLocalSync()
      ..result = Left(ConnectionFailure(message: 'Échange refusé.'));
    final bloc = SyncBloc(
      GetSyncData(_Data()),
      runLocal: RunLocalSync(repository),
    );
    bloc.add(
      const LocalSyncRequested(LocalSyncAction.importQr, value: 'invalid'),
    );
    await bloc.stream.firstWhere((s) => !s.busy && s.message.isNotEmpty);
    expect(bloc.state.complete, false);
    expect(bloc.state.message, 'Échange refusé.');
    await bloc.close();
  });
}
