import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

/// Accès aux données de la feature « Patients ».
abstract class PatientsRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord). La fiche
  /// affichée est celle du dossier ouvert.
  Future<Either<Failure, PatientsData>> getPatientsData({PatientScope? scope});

  /// Ouvre la fiche d'un séjour : la trace d'ouverture est enregistrée.
  /// [keepCurrent] : trace le dossier déjà ouvert, sans en changer.
  /// Renvoie le séjour réellement ouvert.
  Future<Either<Failure, String?>> openFile(
    String? admissionId, {
    bool keepCurrent = false,
  });

  /// Admet un patient. Renvoie l'identifiant du séjour.
  Future<Either<Failure, String>> admit(NewAdmission admission);

  /// « J'ai vu le patient » : l'alarme « non vu » repart de zéro.
  Future<Either<Failure, Unit>> markSeen(String admissionId);

  Future<Either<Failure, Unit>> addClinicalFollowup(
    ClinicalFollowupInput input,
  );

  Future<Either<Failure, Unit>> updatePatient(PatientEditInput input);

  /// Sortie : [kind] est le libellé choisi.
  Future<Either<Failure, Unit>> discharge(String admissionId, String kind);
}
