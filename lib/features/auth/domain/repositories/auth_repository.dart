import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';

/// Accès aux données de la feature « Accès ». Tout se vérifie sur l'appareil,
/// sans serveur.
abstract class AuthRepository {
  Future<Either<Failure, AccessContext>> getAccessContext();

  /// Où commencer au démarrage. Ouvre la base si l'appareil est rattaché.
  Future<Either<Failure, StartPoint>> getStartPoint();

  /// Session encore ouverte (démarrage sur `StartPoint.home`).
  Future<Either<Failure, Session>> currentSession();

  /// Établissement désigné par son code court.
  Future<Either<Failure, EstablishmentRef>> checkEstablishment(String code);

  /// Connexion complète. Le personnel donne le code de l'établissement et son
  /// nom complet ; le créateur, sans code, son adresse e-mail.
  Future<Either<Failure, Session>> signIn(
    String identifier,
    String password, {
    String? establishmentCode,
  });

  /// Retrouve le compte d'un code d'activation.
  Future<Either<Failure, InvitedAccount>> checkInvite(String code);

  /// Active le compte : la personne choisit son mot de passe.
  Future<Either<Failure, Session>> activate(String code, String password);

  /// Rouvre la session du dernier compte avec le verrou du téléphone.
  Future<Either<Failure, Session>> unlock();
}
