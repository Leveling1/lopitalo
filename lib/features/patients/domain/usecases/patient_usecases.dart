import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:lopitalo/features/patients/domain/usecases/validate_admission_step.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import '../entities/clinical_followup.dart';
import '../entities/pediatric_admission.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';

/// Lit les patients du service et la fiche du dossier ouvert.
class GetPatientsData extends UseCase<PatientsData, NoParams> {
  GetPatientsData(this._repository, this._current);

  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, PatientsData>> call(NoParams params) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.getPatientsData(
      scope: params is PatientScope ? params : null,
    );
  }
}

/// Ouvre la fiche d'un séjour et trace qui l'a ouverte.
class OpenPatientFile extends UseCase<String?, OpenFileParams> {
  OpenPatientFile(this._repository, this._current);

  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, String?>> call(OpenFileParams params) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.openFile(
      params.admissionId,
      keepCurrent: params.keepCurrent,
    );
  }
}

class OpenFileParams extends Equatable {
  /// Un dossier vient d'être choisi.
  const OpenFileParams(this.admissionId) : keepCurrent = false;

  /// L'écran de la fiche s'affiche : le dossier déjà ouvert reste ouvert, même
  /// si la liste affichée est en retard. [admissionId] ne sert que s'il n'y en
  /// a aucun.
  const OpenFileParams.shown(this.admissionId) : keepCurrent = true;

  final String? admissionId;
  final bool keepCurrent;

  @override
  List<Object?> get props => [admissionId, keepCurrent];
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
    for (final step in [0, 1, 2]) {
      final result = await ValidateAdmissionStep()(
        AdmissionStepParams(step, admission),
      );
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) return Left(failure);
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

/// Ajoute une observation datée sans écraser les précédentes.
class AddClinicalFollowup extends UseCase<Unit, ClinicalFollowupInput> {
  AddClinicalFollowup(this._repository, this._current);
  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(ClinicalFollowupInput input) async {
    final denied = _current.deniedUnless({Permissions.notesWrite});
    if (denied != null) return Left(denied);
    if (input.admissionId.isEmpty ||
        (input.priorityId == null &&
            input.values.values.every((v) => v.trim().isEmpty))) {
      return const Left(
        ValidationFailure(
          'Renseignez au moins une rubrique ou changez le statut.',
        ),
      );
    }
    if (input.editEntryId != null &&
        (input.editEntryId!.isEmpty ||
            input.priorityId != null ||
            input.values.length != 1 ||
            input.values.values.single.trim().isEmpty)) {
      return const Left(
        ValidationFailure('Renseignez l’information à corriger.'),
      );
    }
    if (input.priorityId != null) {
      final denied = _current.deniedUnless({Permissions.patientAdmit});
      if (denied != null) return Left(denied);
    }
    if (input.values.keys.any(
      (section) => section.code == ClinicalSection.priority.code,
    )) {
      return const Left(
        ValidationFailure('Choisissez un statut dans la liste.'),
      );
    }
    if (input.values.keys.map((section) => section.code).toSet().length !=
        input.values.length) {
      return const Left(
        ValidationFailure('Renseignez chaque rubrique une seule fois.'),
      );
    }
    return _repository.addClinicalFollowup(input);
  }
}

/// Corrige l'identité et le motif du séjour affiché.
class UpdatePatient extends UseCase<Unit, PatientEditInput> {
  UpdatePatient(this._repository, this._current);
  final PatientsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(PatientEditInput input) async {
    final denied = _current.deniedUnless({Permissions.patientAdmit});
    if (denied != null) return Left(denied);
    if (input.admissionId.isEmpty) {
      return const Left(ValidationFailure('Aucun séjour sélectionné.'));
    }
    final admission = NewAdmission(
      lastName: input.lastName,
      firstName: input.firstName,
      sex: input.sex,
      age: input.age,
      reason: input.reason,
      history: '',
      contactPhone: input.contactPhone,
      levelIndex: 0,
      pediatric: input.allowUnknownSex ? const PediatricAdmission() : null,
    );
    for (final step in [0, 1]) {
      final result = await ValidateAdmissionStep()(
        AdmissionStepParams(step, admission),
      );
      final failure = result.fold((f) => f, (_) => null);
      if (failure != null) return Left(failure);
    }
    return _repository.updatePatient(input);
  }
}
