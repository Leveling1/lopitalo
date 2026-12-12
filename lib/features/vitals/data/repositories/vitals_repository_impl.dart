import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class VitalsRepositoryImpl implements VitalsRepository {
  VitalsRepositoryImpl(this._local);

  final VitalsLocalDataSource _local;

  @override
  Future<Either<Failure, VitalsData>> getVitalsData() async {
    try {
      return Right(await _local.readVitalsData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
