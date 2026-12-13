import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

/// Accès aux données de la feature « Accueil ».
abstract class HomeRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, HomeOverview>> getHomeOverview();

  /// Le patient touché devient le dossier ouvert.
  Future<Either<Failure, Unit>> openPatient(
    String patientId,
    String? admissionId,
  );

  /// Prépare la saisie de la demande touchée au laboratoire.
  Future<Either<Failure, Unit>> openExamRequest(String requestId);

  /// Coche une tâche faite.
  Future<Either<Failure, Unit>> completeTask(String taskId);
}
