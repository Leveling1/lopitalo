import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Accès aux données de la feature « Inscription d'un établissement ».
abstract class EstablishmentRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft();
}
