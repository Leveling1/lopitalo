import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/password_policy.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

class ActivationParams extends Equatable {
  const ActivationParams({
    required this.identifier,
    required this.code,
    required this.password,
    required this.confirmation,
  });

  final String identifier;
  final String code;
  final String password;
  final String confirmation;

  @override
  List<Object?> get props => [identifier, code];
}

/// Active un compte créé par l'établissement : la personne choisit son mot
/// de passe (docs/securite.md §4.2).
class ActivateAccount extends UseCase<Session, ActivationParams> {
  ActivateAccount(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Session>> call(ActivationParams params) async {
    if (!PasswordPolicy.isValid(
      params.password,
      identifier: params.identifier,
    )) {
      return const Left(
        ValidationFailure('Le mot de passe ne respecte pas les règles.'),
      );
    }
    if (params.password != params.confirmation) {
      return const Left(
        ValidationFailure('Les deux mots de passe sont différents.'),
      );
    }
    return _repository.activate(
      params.identifier.trim(),
      params.code.trim().toUpperCase(),
      params.password,
    );
  }
}
