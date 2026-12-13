import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../entities/backend_sync.dart';

abstract class BackendSyncRepository {
  Future<Either<Failure, BackendSyncResult>> synchronize();
}
