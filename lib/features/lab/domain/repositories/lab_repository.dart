import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/clinical/vital_flags.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';

/// Valeur saisie d'un paramètre : nombre ou texte, et sa lecture.
typedef LabValue = ({double? number, String? text, VitalFlag? flag});

/// Accès aux données de la feature « Laboratoire ».
abstract class LabRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  /// [requestId] : demande choisie dans la file, à saisir.
  Future<Either<Failure, LabData>> getLabData(String? requestId);

  /// Demande des examens pour le patient du dossier ouvert.
  Future<Either<Failure, Unit>> requestExams(
    List<String> examTypeIds, {
    required bool urgent,
    List<String> examNames = const [],
  });

  /// L'échantillon est arrivé au laboratoire.
  Future<Either<Failure, Unit>> receive(String requestId);

  /// Enregistre le résultat d'une demande, par paramètre.
  Future<Either<Failure, Unit>> recordResult(
    String requestId,
    Map<String, LabValue> values,
    String comment,
  );
}
