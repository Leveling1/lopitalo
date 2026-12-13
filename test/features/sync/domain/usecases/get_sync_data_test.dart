import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import '../../data/local_engine/sync_test_stack.dart';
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
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(Right(sample));
    final result = await GetSyncData(repository)(NoParams());
    expect(result, Right<Failure, SyncData>(sample));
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
