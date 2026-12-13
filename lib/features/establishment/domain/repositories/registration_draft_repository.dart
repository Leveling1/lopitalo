import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../entities/registration_draft.dart';

abstract class RegistrationDraftRepository {
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft();
}
