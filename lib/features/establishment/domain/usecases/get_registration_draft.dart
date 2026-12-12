import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';

/// Lit les données affichées par la feature « Inscription d'un établissement ».
class GetRegistrationDraft extends UseCase<RegistrationDraft, NoParams> {
  GetRegistrationDraft(this._repository);

  final EstablishmentRepository _repository;

  @override
  Future<Either<Failure, RegistrationDraft>> call(NoParams params) =>
      _repository.getRegistrationDraft();
}
