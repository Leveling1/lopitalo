import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';

/// Lit les patients du service. Paramètre : séjour affiché (ou `null`).
class GetPatientsData extends UseCase<PatientsData, String?> {
  GetPatientsData(this._repository, this._current);

  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, PatientsData>> call(String? admissionId) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.getPatientsData(admissionId);
  }
}

/// Ouvre la fiche d'un patient et trace qui l'a ouverte.
class OpenPatientFile extends UseCase<Unit, PatientFile> {
  OpenPatientFile(this._repository, this._current);

  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(PatientFile file) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.openFile(file.patientId, file.admissionId);
  }
}

/// Admet un patient dans le lit proposé.
class AdmitPatient extends UseCase<String, NewAdmission> {
  AdmitPatient(this._repository, this._current);

  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, String>> call(NewAdmission admission) async {
    final denied = _current.deniedUnless({Permissions.patientAdmit});
    if (denied != null) return Left(denied);
    if (admission.lastName.trim().isEmpty ||
        admission.firstName.trim().isEmpty) {
      return const Left(ValidationFailure('Indiquez le nom et le prénom.'));
    }
    final age = admission.age.trim();
    if (age.isNotEmpty) {
      final years = int.tryParse(age);
      if (years == null || years < 0 || years > 130) {
        return const Left(ValidationFailure("L'âge n'est pas valable."));
      }
    }
    if (admission.reason.trim().isEmpty) {
      return const Left(
        ValidationFailure("Indiquez le motif d'hospitalisation."),
      );
    }
    return _repository.admit(admission);
  }
}

/// « J'ai vu le patient ».
class MarkPatientSeen extends UseCase<Unit, String> {
  MarkPatientSeen(this._repository, this._current);

  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(String admissionId) async {
    final denied = _current.deniedUnless({
      Permissions.vitalsWrite,
      Permissions.careWrite,
    });
    if (denied != null) return Left(denied);
    return _repository.markSeen(admissionId);
  }
}

class DischargeParams extends Equatable {
  const DischargeParams(this.admissionId, this.kind);

  final String admissionId;
  final String kind;

  @override
  List<Object?> get props => [admissionId, kind];
}

/// Fait sortir un patient : le lit devient libre, le séjour va aux archives.
class DischargePatient extends UseCase<Unit, DischargeParams> {
  DischargePatient(this._repository, this._current);

  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(DischargeParams params) async {
    final denied = _current.deniedUnless({Permissions.patientAdmit});
    if (denied != null) return Left(denied);
    return _repository.discharge(params.admissionId, params.kind);
  }
}
