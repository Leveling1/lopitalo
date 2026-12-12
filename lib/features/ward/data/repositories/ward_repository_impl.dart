import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_local_datasource.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class WardRepositoryImpl implements WardRepository {
  WardRepositoryImpl(this._local);

  final WardLocalDataSource _local;

  @override
  Future<Either<Failure, WardPlan>> getWardPlan() async {
    try {
      return Right(await _local.readWardPlan());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
