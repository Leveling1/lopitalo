import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';

/// Lit les données affichées par la feature « Patients ».
class GetPatientsData extends UseCase<PatientsData, NoParams> {
  GetPatientsData(this._repository);

  final PatientsRepository _repository;

  @override
  Future<Either<Failure, PatientsData>> call(NoParams params) =>
      _repository.getPatientsData();
}
