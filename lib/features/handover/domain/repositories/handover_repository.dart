import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';

/// Accès aux données de la feature « Transmissions ».
abstract class HandoverRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, HandoverData>> getHandoverData();

  /// Note pour le patient du dossier ouvert.
  Future<Either<Failure, Unit>> addNote(String text);

  /// Tâche à heure fixe pour le patient du dossier ouvert ; [forMe] : pour
  /// le compte connecté seulement, sinon pour l'équipe du service.
  Future<Either<Failure, Unit>> addTask(
    String text,
    DateTime dueAt, {
    required bool forMe,
  });

  /// Coche ou décoche une tâche.
  Future<Either<Failure, Unit>> setTaskDone(String taskId, bool done);

  /// Ouvre le dossier du patient d'une tâche.
  Future<Either<Failure, Unit>> openTask(CareTask task);
}
