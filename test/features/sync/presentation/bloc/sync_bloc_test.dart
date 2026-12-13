import 'package:dartz/dartz.dart';
import 'package:lopitalo/features/sync/domain/repositories/local_sync_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../data/local_engine/sync_test_stack.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';

class _FakeRepository implements SyncRepository {
  _FakeRepository(this.result);

  Either<Failure, SyncData> result;

  @override
  Future<Either<Failure, SyncData>> getSyncData() async => result;
}

SyncBloc _bloc(Either<Failure, SyncData> result) =>
    SyncBloc(GetSyncData(_FakeRepository(result)));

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
    'QR invitation : prépare le code sans moteur de partage local',
    () async {
      final bloc = _bloc(Right(sample));
      bloc.add(
        const LocalSyncRequested(
          LocalSyncAction.importQr,
          value: '{"kind":"lopitalo.invite.v1","code":"FICT12"}',
        ),
      );
      final state = await bloc.stream.firstWhere((s) => s.complete);
      expect(state.invitationCode, 'FICT12');
      expect(state.enrolled, isFalse);
      bloc.add(const SyncScanOpened());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.invitationCode, isNull);
      expect(bloc.state.complete, isFalse);
      await bloc.close();
    },
  );

  test("commence à l'état initial", () {
    final bloc = _bloc(Right(sample));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(Right(sample));
    bloc.add(const SyncRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const SyncState(status: LoadStatus.loading),
        SyncState(status: LoadStatus.success, data: sample),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const SyncRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(SyncState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
  test(
    'retire les données affichées si la session locale devient indisponible',
    () async {
      final repository = _FakeRepository(Right(sample));
      final bloc = SyncBloc(GetSyncData(repository));
      bloc.add(const SyncRequested());
      await bloc.stream.firstWhere((s) => s.status == LoadStatus.success);
      repository.result = Left(CasheFailure());
      bloc.add(const SyncRequested());
      await bloc.stream.firstWhere((s) => s.status == LoadStatus.failure);
      expect(bloc.state.data, isNull);
      await bloc.close();
    },
  );
}
