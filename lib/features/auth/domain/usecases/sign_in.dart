import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/establishment_code.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

class SignInParams extends Equatable {
  const SignInParams(this.identifier, this.password, {this.establishmentCode});

  final String identifier;
  final String password;

  /// Code de l'établissement, pour le personnel. `null` : le créateur de
  /// l'établissement, qui se connecte avec son adresse e-mail.
  final String? establishmentCode;

  @override
  List<Object?> get props => [identifier, establishmentCode];
}

/// Connexion vérifiée sur l'appareil : code de l'établissement, nom complet et
/// mot de passe pour le personnel ; e-mail et mot de passe pour le créateur.
class SignIn extends UseCase<Session, SignInParams> {
  SignIn(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Session>> call(SignInParams params) async {
    if (params.identifier.trim().isEmpty || params.password.isEmpty) {
      return const Left(
        ValidationFailure('Saisissez votre identifiant et votre mot de passe.'),
      );
    }
    final code = params.establishmentCode;
    if (code == null) {
      if (!params.identifier.contains('@')) {
        return const Left(ValidationFailure('Saisissez votre adresse e-mail.'));
      }
    } else if (EstablishmentCode.normalize(code).length !=
        EstablishmentCode.length) {
      return const Left(
        ValidationFailure("Saisissez d'abord le code de l'établissement."),
      );
    }
    return _repository.signIn(
      params.identifier.trim(),
      params.password,
      establishmentCode: code,
    );
  }
}
