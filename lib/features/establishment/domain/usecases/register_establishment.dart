import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/access/password_policy.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';

/// Crée l'établissement sur ce premier appareil, sans internet.
///
/// Vérifie d'abord la saisie : l'assistant peut laisser passer une étape
/// incomplète, mais rien n'est créé tant que tout n'est pas correct.
class RegisterEstablishment
    extends UseCase<(RegistrationResult, Session), EstablishmentSetup> {
  RegisterEstablishment(this._repository);

  final EstablishmentRepository _repository;

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Future<Either<Failure, (RegistrationResult, Session)>> call(
    EstablishmentSetup setup,
  ) async {
    final error = validate(setup);
    if (error != null) return Left(ValidationFailure(error));
    return _repository.register(setup);
  }

  /// Premier problème de la saisie, ou `null` si tout est correct.
  static String? validate(EstablishmentSetup s) {
    if (s.name.trim().isEmpty) return "Indiquez le nom de l'établissement.";
    if (s.timezone.trim().isEmpty) return 'Indiquez le fuseau horaire.';
    if (s.services.where((x) => !x.technical).isEmpty) {
      return 'Ajoutez au moins un service.';
    }
    final names = <String>{};
    for (final service in s.services) {
      final name = service.name.trim().toLowerCase();
      if (name.isEmpty) return "Un service n'a pas de nom.";
      if (!names.add(name)) {
        return 'Le service « ${service.name} » est en double.';
      }
    }
    if (s.roles.isEmpty) return 'Gardez au moins un rôle.';
    final admin = s.roles.where(
      (r) => r.isSystem && r.permissions.contains(Permissions.usersManage),
    );
    if (admin.isEmpty) {
      return 'Le rôle administrateur doit pouvoir gérer le personnel.';
    }
    if (s.priorities.isEmpty) return 'Gardez au moins un niveau de priorité.';
    if (s.labReminderMin <= 0) return 'Le rappel du labo doit être positif.';
    final o = s.owner;
    if (o.lastName.trim().isEmpty || o.firstName.trim().isEmpty) {
      return 'Indiquez votre nom et votre prénom.';
    }
    if (!_email.hasMatch(o.email.trim())) return 'Adresse e-mail invalide.';
    if (!PasswordPolicy.isValid(o.password, identifier: o.email.trim())) {
      return 'Le mot de passe ne respecte pas les règles.';
    }
    return null;
  }
}
