import 'package:dartz/dartz.dart';
import '../entities/registration_location.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';

/// Lit les données affichées par la feature « Inscription d'un établissement ».
class GetRegistrationDraft extends UseCase<RegistrationDraft, NoParams> {
  GetRegistrationDraft(this._repository);

  final EstablishmentRepository _repository;

  @override
  Future<Either<Failure, RegistrationDraft>> call(NoParams params) async =>
      (await _repository.getRegistrationDraft()).map((draft) {
        if ((draft.country.isEmpty ||
                draft.country == RegistrationLocation.defaultCountry) &&
            draft.city.trim().isEmpty) {
          return draft.copyWith(
            country: RegistrationLocation.defaultCountry,
            city: RegistrationLocation.defaultCity,
            timezone: RegistrationLocation.defaultTimezone,
          );
        }
        return draft;
      });
}
