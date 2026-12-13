import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';

/// Où envoyer la personne au démarrage (accueil, connexion, verrou, accueil
/// de l'application).
class GetStartPoint extends UseCase<StartPoint, NoParams> {
  GetStartPoint(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, StartPoint>> call(NoParams params) =>
      _repository.getStartPoint();
}
