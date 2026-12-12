import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/sync/data/data_sources/local_datasource/sync_fixtures.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';

class _FakeRepository implements SyncRepository {
  _FakeRepository(this.result);

  final Either<Failure, SyncData> result;

  @override
  Future<Either<Failure, SyncData>> getSyncData() async => result;
}

SyncBloc _bloc(Either<Failure, SyncData> result) =>
    SyncBloc(GetSyncData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(SyncFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(SyncFixtures.data));
    bloc.add(const SyncRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const SyncState(status: LoadStatus.loading),
        const SyncState(status: LoadStatus.success, data: SyncFixtures.data),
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
}
