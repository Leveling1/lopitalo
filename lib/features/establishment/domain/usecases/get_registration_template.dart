import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_template.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';

/// Lit le modèle de départ de l'assistant d'inscription.
class GetRegistrationTemplate extends UseCase<RegistrationTemplate, NoParams> {
  GetRegistrationTemplate(this._repository);

  final EstablishmentRepository _repository;

  @override
  Future<Either<Failure, RegistrationTemplate>> call(NoParams params) =>
      _repository.getTemplate();
}
