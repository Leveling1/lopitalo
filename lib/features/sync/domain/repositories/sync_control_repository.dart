import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../entities/sync_conflict.dart';

abstract class SyncControlRepository {
  Future<Either<Failure, void>> resolve(ResolveSyncConflictParams params);
  Stream<void> watch();
}
