import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Verrouille l'application (mise en veille, inactivité).
class LockSession extends UseCase<Unit, NoParams> {
  LockSession(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      _repository.lock();
}
