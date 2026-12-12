import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';

/// Accès aux données de la feature « Accès ».
abstract class AuthRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, AccessContext>> getAccessContext();

  /// Ouvre une session pour [identifier] (vérification locale).
  Future<Either<Failure, Session>> signIn(String identifier);
}
