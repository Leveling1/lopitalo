import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/registration_draft.dart';
import '../entities/registration_validation.dart';
import 'validate_registration_step.dart';
import '../repositories/registration_store.dart';

class SubmitRegistrationParams {
  const SubmitRegistrationParams(this.draft, this.password);
  final RegistrationDraft draft;
  final String password;
}

class SubmitRegistration extends UseCase<bool, SubmitRegistrationParams> {
  SubmitRegistration(this.store);
  final RegistrationStore store;
  @override
  Future<Either<Failure, bool>> call(SubmitRegistrationParams p) async {
    final d = p.draft;
    final validation = await ValidateRegistrationStep()((d, 5));
    if (validation.isLeft()) {
      return validation.fold((f) => Left(f), (_) => const Right(false));
    }
    final errors = <String, String>{};
    if (d.type.trim().isEmpty) {
      return const Left(
        RegistrationValidation({
          'type': 'Choisissez le type de l’établissement.',
        }, step: 0),
      );
    }
    if (d.admin.lastName.trim().isEmpty) {
      errors['lastName'] = 'Saisissez votre nom.';
    }
    if (d.admin.firstName.trim().isEmpty) {
      errors['firstName'] = 'Saisissez votre prénom.';
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(d.admin.email.trim())) {
      errors['email'] = 'Saisissez une adresse e-mail valide.';
    }
    if (p.password.length < 8) {
      errors['password'] =
          'Le mot de passe doit contenir au moins 8 caractères.';
    }
    if (errors.isNotEmpty) return Left(RegistrationValidation(errors, step: 5));
    return store.submit(d, p.password);
  }
}

class VerifyRegistration extends UseCase<void, (RegistrationDraft, String)> {
  VerifyRegistration(this.store);
  final RegistrationStore store;
  @override
  Future<Either<Failure, void>> call((RegistrationDraft, String) p) =>
      store.verify(p.$1, p.$2);
}

class ResendRegistration extends UseCase<void, String> {
  ResendRegistration(this.store);
  final RegistrationStore store;
  @override
  Future<Either<Failure, void>> call(String email) => store.resend(email);
}
