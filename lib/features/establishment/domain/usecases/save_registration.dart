import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/registration_draft.dart';
import '../repositories/registration_store.dart';

class SaveRegistration extends UseCase<void, RegistrationDraft> {
  SaveRegistration(this.store);
  final RegistrationStore store;
  @override
  Future<Either<Failure, void>> call(RegistrationDraft params) =>
      store.save(params);
}
