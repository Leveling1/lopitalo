import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';

/// Accès aux données de la feature « Accès ». Tout se vérifie sur l'appareil,
/// sans serveur.
abstract class AuthRepository {
  Future<Either<Failure, AccessContext>> getAccessContext();

  /// Connexion complète : identifiant et mot de passe.
  Future<Either<Failure, Session>> signIn(String identifier, String password);

  /// Retrouve le compte d'un code d'activation.
  Future<Either<Failure, InvitedAccount>> checkInvite(
    String identifier,
    String code,
  );

  /// Active le compte : la personne choisit son mot de passe.
  Future<Either<Failure, Session>> activate(
    String identifier,
    String code,
    String password,
  );

  /// Rouvre la session du dernier compte avec le verrou du téléphone.
  Future<Either<Failure, Session>> unlock();

  /// Verrouille (la session reste, le verrou du téléphone la rouvre).
  Future<Either<Failure, Unit>> lock();

  /// Ferme la session. Les données restent chiffrées sur l'appareil.
  Future<Either<Failure, Unit>> signOut();
}
