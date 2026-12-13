import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/registration_draft.dart';
import '../entities/registration_location.dart';
import '../entities/registration_validation.dart';

/// Valide toutes les étapes précédant la destination, même avec un raccourci.
class ValidateRegistrationStep extends UseCase<void, (RegistrationDraft, int)> {
  @override
  Future<Either<Failure, void>> call((RegistrationDraft, int) p) async {
    final (d, target) = p;
    final errors = <String, String>{};
    if (target > 0) {
      if (d.name.trim().isEmpty) {
        errors['name'] = 'Saisissez le nom de l’établissement.';
      }
      if (!RegistrationLocation.countries.contains(d.country)) {
        errors['country'] = 'Choisissez un pays.';
      }
      if (d.city.trim().isEmpty ||
          RegistrationLocation.timezone(d.country, d.city) != d.timezone) {
        errors['city'] = 'Choisissez une ville de ce pays.';
      }
      if (errors.isNotEmpty) {
        return Left(RegistrationValidation(errors, step: 0));
      }
    }
    if (target > 1 && d.services.isEmpty) {
      return const Left(
        RegistrationValidation({
          'services': 'Ajoutez au moins un service avant de continuer.',
        }, step: 1),
      );
    }
    if (target > 2 && d.rooms.isEmpty) {
      return const Left(
        RegistrationValidation({
          'rooms': 'Ajoutez au moins une salle avant de continuer.',
        }, step: 2),
      );
    }
    return const Right(null);
  }
}
