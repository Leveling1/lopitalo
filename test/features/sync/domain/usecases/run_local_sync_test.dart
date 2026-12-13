import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/sync/domain/repositories/local_sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_local_sync.dart';

class RecordingLocalSync implements LocalSyncRepository {
  final calls = <LocalSyncParams>[];
  Either<Failure, LocalSyncResult> result = const Right(
    LocalSyncResult(codes: ['a', 'b']),
  );
  @override
  Future<Either<Failure, LocalSyncResult>> execute(
    LocalSyncAction action, {
    String? value,
  }) async {
    calls.add(LocalSyncParams(action, value: value));
    return result;
  }
}

void main() {
  test('transmet le fragment à importer et propage le résultat', () async {
    final repository = RecordingLocalSync();
    final result = await RunLocalSync(repository)(
      const LocalSyncParams(LocalSyncAction.importQr, value: 'fragment'),
    );
    expect(result, repository.result);
    expect(repository.calls.single.value, 'fragment');
    expect(repository.calls.single.action, LocalSyncAction.importQr);
  });
  test('propage le Failure sans exception vers le bloc', () async {
    final repository = RecordingLocalSync()..result = Left(CasheFailure());
    expect(
      await RunLocalSync(repository)(
        const LocalSyncParams(LocalSyncAction.start),
      ),
      repository.result,
    );
  });
}
