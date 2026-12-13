import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_conflict.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_control_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/resolve_sync_conflict.dart';

class Control implements SyncControlRepository {
  ResolveSyncConflictParams? received;
  Either<Failure, void> result = const Right(null);
  @override
  Future<Either<Failure, void>> resolve(
    ResolveSyncConflictParams params,
  ) async {
    received = params;
    return result;
  }

  @override
  Stream<void> watch() => Stream<void>.value(null);
}

void main() {
  const params = ResolveSyncConflictParams(
    SyncConflict(
      table: 'patients',
      rowId: 'fictif',
      field: 'phone',
      operationIds: ['a', 'b'],
      winnerHlc: 'clock',
      versions: [],
    ),
    1,
  );
  test(
    'transmet uniquement les références des versions et propage le résultat',
    () async {
      final repository = Control();
      expect(await ResolveSyncConflict(repository)(params), repository.result);
      expect(repository.received, same(params));
      repository.result = const Left(PermissionFailure());
      expect(await ResolveSyncConflict(repository)(params), repository.result);
    },
  );
  test('expose le flux local via le use case', () async {
    final result = await WatchSyncActivity(Control())(NoParams());
    await result.fold(
      (_) async => fail('Flux attendu'),
      (stream) => expectLater(stream, emitsInOrder([null, emitsDone])),
    );
  });
}
