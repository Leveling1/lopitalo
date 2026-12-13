import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/backend_sync.dart';
import '../repositories/backend_sync_repository.dart';

class RunBackendSync extends UseCase<BackendSyncResult, NoParams> {
  RunBackendSync(this.repository);
  final BackendSyncRepository repository;

  @override
  Future<Either<Failure, BackendSyncResult>> call(NoParams params) =>
      repository.synchronize();
}
