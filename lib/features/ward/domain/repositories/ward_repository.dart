import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';

/// Accès aux données de la feature « Plan des lits ».
abstract class WardRepository {
  /// Plan des lits du service affiché, lu dans la base locale.
  Future<Either<Failure, WardPlan>> getWardPlan();

  /// Change le service affiché parmi ceux autorisés au compte.
  Future<Either<Failure, Unit>> selectService(String unitId);

  /// Choisit un lit : ouvre le dossier de son patient, ou le propose pour
  /// la prochaine admission s'il est libre.
  Future<Either<Failure, Unit>> selectBed(WardBed bed);

  /// « Marquer vu » le patient d'un lit.
  Future<Either<Failure, Unit>> markSeen(String admissionId);

  /// Déplace le patient du dossier ouvert vers le lit [bedId].
  Future<Either<Failure, Unit>> changeBed(String bedId, String reason);

  /// Met un lit hors service, ou le remet en service.
  Future<Either<Failure, Unit>> setBedAvailable(String bedId, bool available);

  /// Ajoute une salle et ses lits au service affiché.
  Future<Either<Failure, Unit>> addRoom(String name, List<String> beds);

  /// Modifie la salle sans changer l'identité des lits conservés.
  Future<Either<Failure, Unit>> updateRoom(
    String roomId,
    String name,
    String prefix,
    List<String> beds,
  );

  /// Supprime logiquement une salle vide et ses lits.
  Future<Either<Failure, Unit>> deleteRoom(String roomId);
}
