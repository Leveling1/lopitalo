import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_local_datasource.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._local);

  final HomeLocalDataSource _local;

  @override
  Future<Either<Failure, HomeOverview>> getHomeOverview() async {
    try {
      return Right(await _local.readHomeOverview());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
