import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/registration_draft.dart';
import '../repositories/registration_draft_repository.dart';

class GetRegistrationDraft extends UseCase<RegistrationDraft, NoParams> {
  GetRegistrationDraft(this.repository);
  final RegistrationDraftRepository repository;
  @override
  Future<Either<Failure, RegistrationDraft>> call(NoParams params) =>
      repository.getRegistrationDraft();
}
