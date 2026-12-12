import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

class SignInParams extends Equatable {
  const SignInParams(this.identifier, this.password);

  final String identifier;
  final String password;

  @override
  List<Object?> get props => [identifier];
}

/// Connexion avec un identifiant et un mot de passe, vérifiés sur l'appareil.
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
    return _repository.signIn(params.identifier.trim(), params.password);
  }
}
