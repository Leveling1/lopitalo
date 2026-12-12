import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_local_datasource.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class LabRepositoryImpl implements LabRepository {
  LabRepositoryImpl(this._local);

  final LabLocalDataSource _local;

  @override
  Future<Either<Failure, LabData>> getLabData() async {
    try {
      return Right(await _local.readLabData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
