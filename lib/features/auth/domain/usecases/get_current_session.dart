import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Session encore ouverte au démarrage.
class GetCurrentSession extends UseCase<Session, NoParams> {
  GetCurrentSession(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Session>> call(NoParams params) =>
      _repository.currentSession();
}
