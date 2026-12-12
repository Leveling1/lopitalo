import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/sync/data/data_sources/local_datasource/sync_fixtures.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';

class _FakeRepository implements SyncRepository {
  _FakeRepository(this.result);

  final Either<Failure, SyncData> result;
  int calls = 0;

  @override
  Future<Either<Failure, SyncData>> getSyncData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(SyncFixtures.data));
    final result = await GetSyncData(repository)(NoParams());
    expect(result, const Right<Failure, SyncData>(SyncFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetSyncData(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, SyncData>(failure));
  });
}
