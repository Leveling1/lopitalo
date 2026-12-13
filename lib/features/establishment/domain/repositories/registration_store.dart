import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../entities/registration_draft.dart';

abstract class RegistrationStore {
  Future<Either<Failure, void>> save(RegistrationDraft draft);
  Future<Either<Failure, bool>> submit(
    RegistrationDraft draft,
    String password,
  );
  Future<Either<Failure, void>> verify(RegistrationDraft draft, String code);
  Future<Either<Failure, void>> resend(String email);
}
