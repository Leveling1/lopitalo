import 'package:lopitalo/core/errors/app_failures.dart';
import '../../domain/entities/sync_conflict.dart';
import '../../domain/repositories/sync_control_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/sync/data/data_sources/local_datasource/sync_local_datasource.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class SyncRepositoryImpl implements SyncRepository, SyncControlRepository {
  SyncRepositoryImpl(this._local);

  final SyncLocalDataSource _local;

  @override
  Stream<void> watch() => _local.watch();

  @override
  Future<Either<Failure, void>> resolve(
    ResolveSyncConflictParams params,
  ) async {
    try {
      await _local.resolve(params);
      return const Right(null);
    } on StateError catch (error) {
      return Left(ValidationFailure(error.message.toString()));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }

  @override
  Future<Either<Failure, SyncData>> getSyncData() async {
    try {
      return Right(await _local.readSyncData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
