import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class PatientsRepositoryImpl implements PatientsRepository {
  PatientsRepositoryImpl(this._local);

  final PatientsLocalDataSource _local;

  @override
  Future<Either<Failure, PatientsData>> getPatientsData() async {
    try {
      return Right(await _local.readPatientsData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
