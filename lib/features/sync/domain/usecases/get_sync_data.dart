import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_repository.dart';

/// Lit les données affichées par la feature « Synchronisation ».
class GetSyncData extends UseCase<SyncData, NoParams> {
  GetSyncData(this._repository);

  final SyncRepository _repository;

  @override
  Future<Either<Failure, SyncData>> call(NoParams params) =>
      _repository.getSyncData();
}
