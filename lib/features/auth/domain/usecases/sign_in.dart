import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Ouvre une session avec un identifiant.
class SignIn extends UseCase<Session, String> {
  SignIn(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Session>> call(String identifier) =>
      _repository.signIn(identifier);
}
