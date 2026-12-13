import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

class AdmissionStepParams {
  const AdmissionStepParams(this.step, this.admission);

  final int step;
  final NewAdmission admission;
}

/// Vérifie les champs avant de quitter une étape de l'admission.
class ValidateAdmissionStep extends UseCase<Unit, AdmissionStepParams> {
  ValidateAdmissionStep({DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final DateTime Function() _now;
  @override
  Future<Either<Failure, Unit>> call(AdmissionStepParams params) async {
    final admission = params.admission;
    if (params.step == 0) {
      if (admission.lastName.trim().isEmpty ||
          admission.firstName.trim().isEmpty) {
        return const Left(ValidationFailure('Indiquez le nom et le prénom.'));
      }
      if ((admission.sex < 0 || admission.sex > 1) &&
          !(admission.pediatric != null && admission.sex == -1)) {
        return const Left(ValidationFailure('Indiquez le sexe.'));
      }
      final age = admission.age.trim();
      if (age.isEmpty && admission.birthDate == null) {
        return const Left(ValidationFailure("Indiquez l'âge."));
      }
      final years = int.tryParse(age);
      if (admission.birthDate == null &&
          (years == null || years < 0 || years > 130)) {
        return const Left(ValidationFailure("L'âge n'est pas valable."));
      }
    }
    if (params.step == 0) {
      final birth = admission.birthDate;
      final now = _now();
      final today = DateTime(now.year, now.month, now.day);
      if (birth != null &&
          (birth.isAfter(today) || birth.isBefore(DateTime(now.year - 130)))) {
        return const Left(
          ValidationFailure('La date de naissance n’est pas valable.'),
        );
      }
      final pediatric = admission.pediatric;
      if (pediatric != null) {
        for (final (label, text) in [
          ('Terme de naissance', pediatric.gestationalAge),
          ('Poids de naissance', pediatric.birthWeight),
        ]) {
          if (text.trim().isEmpty) continue;
          final value = double.tryParse(text.trim().replaceAll(',', '.'));
          if (value == null || !value.isFinite || value <= 0) {
            return Left(
              ValidationFailure('$label : indiquez un nombre positif.'),
            );
          }
        }
      }
    }
    if (params.step == 1 && admission.reason.trim().isEmpty) {
      return const Left(
        ValidationFailure("Indiquez le motif d'hospitalisation."),
      );
    }
    if (params.step == 2 && admission.plannedDischargeAt != null) {
      final now = _now().toLocal();
      final today = DateTime(now.year, now.month, now.day);
      if (admission.plannedDischargeAt!.toLocal().isBefore(today)) {
        return const Left(
          ValidationFailure('La sortie prévue ne peut pas être dans le passé.'),
        );
      }
    }
    return const Right(unit);
  }
}
