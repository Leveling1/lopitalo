import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_template.dart';

/// Accès aux données de la feature « Inscription d'un établissement ».
abstract class EstablishmentRepository {
  /// Modèle de départ de l'assistant.
  Future<Either<Failure, RegistrationTemplate>> getTemplate();

  /// Crée l'établissement, le propriétaire et cet appareil, sans internet.
  /// Ouvre la session du propriétaire.
  Future<Either<Failure, (RegistrationResult, Session)>> register(
    EstablishmentSetup setup,
  );
}
