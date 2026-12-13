import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/sync/domain/entities/backend_sync.dart';
import 'package:lopitalo/features/sync/domain/repositories/backend_sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_backend_sync.dart';

class RecordingRepository implements BackendSyncRepository {
  RecordingRepository(this.result);
  final Either<Failure, BackendSyncResult> result;
  int calls = 0;
  @override
  Future<Either<Failure, BackendSyncResult>> synchronize() async {
    calls++;
    return result;
  }
}

void main() {
  test('le use case transmet le bilan et l’échec du moteur', () async {
    final success = RecordingRepository(
      const Right(BackendSyncResult(sent: 4, received: 2)),
    );
    final result = await RunBackendSync(success)(NoParams());
    expect(success.calls, 1);
    expect(result.fold((_) => 0, (r) => r.sent), 4);
    final failure = ConnectionFailure(message: 'Hors ligne');
    expect(
      await RunBackendSync(RecordingRepository(Left(failure)))(NoParams()),
      Left(failure),
    );
  });
}
