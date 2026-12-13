import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/sync_conflict.dart';
import '../repositories/sync_control_repository.dart';

class ResolveSyncConflict extends UseCase<void, ResolveSyncConflictParams> {
  ResolveSyncConflict(this.repository);
  final SyncControlRepository repository;
  @override
  Future<Either<Failure, void>> call(ResolveSyncConflictParams params) =>
      repository.resolve(params);
}

class WatchSyncActivity extends UseCase<Stream<void>, NoParams> {
  WatchSyncActivity(this.repository);
  final SyncControlRepository repository;
  @override
  Future<Either<Failure, Stream<void>>> call(NoParams params) async =>
      Right(repository.watch());
}
