import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/entities/pediatric_admission.dart';
import 'package:lopitalo/features/patients/domain/usecases/validate_admission_step.dart';

import '../../patients_test_stack.dart';

void main() {
  test('pédiatrie : date exacte sans âge et sexe inconnu acceptés', () async {
    final validate = ValidateAdmissionStep(now: () => DateTime(2026, 12, 13));
    expect(
      (await validate(
        AdmissionStepParams(
          0,
          fakeAdmission(
            age: '',
            sex: -1,
            birthDate: DateTime(2026, 12, 1),
            pediatric: const PediatricAdmission(
              gestationalAge: '38',
              birthWeight: '3,2',
            ),
          ),
        ),
      )).isRight(),
      isTrue,
    );
  });
  test('pédiatrie : date future et mesures illisibles refusées', () async {
    final validate = ValidateAdmissionStep(now: () => DateTime(2026, 12, 13));
    for (final input in [
      fakeAdmission(birthDate: DateTime(2026, 12, 14)),
      fakeAdmission(pediatric: const PediatricAdmission(birthWeight: 'NaN')),
      fakeAdmission(pediatric: const PediatricAdmission(birthWeight: '-1')),
      fakeAdmission(pediatric: const PediatricAdmission(gestationalAge: 'abc')),
    ]) {
      expect((await validate(AdmissionStepParams(0, input))).isLeft(), isTrue);
    }
  });
  test('sortie facultative, date du jour acceptée et passé refusé', () async {
    final now = DateTime(2026, 12, 13, 14);
    final validate = ValidateAdmissionStep(now: () => now);
    for (final date in [null, DateTime(2026, 12, 13), DateTime(2027, 1, 2)]) {
      expect(
        (await validate(
          AdmissionStepParams(2, fakeAdmission(plannedDischargeAt: date)),
        )).isRight(),
        isTrue,
      );
    }
    expect(
      (await validate(
        AdmissionStepParams(
          2,
          fakeAdmission(plannedDischargeAt: DateTime(2026, 12, 12)),
        ),
      )).isLeft(),
      isTrue,
    );
  });
  final validate = ValidateAdmissionStep();
  for (final value in [
    fakeAdmission(lastName: ' '),
    fakeAdmission(firstName: ''),
    fakeAdmission(sex: -1),
    fakeAdmission(sex: 2),
    fakeAdmission(age: ''),
    fakeAdmission(age: 'abc'),
    fakeAdmission(age: '-1'),
    fakeAdmission(age: '131'),
  ]) {
    test('identité incomplète ou invalide : refus ${value.props}', () async {
      expect((await validate(AdmissionStepParams(0, value))).isLeft(), isTrue);
    });
  }
  for (final age in ['0', '130']) {
    test('âge limite $age accepté sans motif à la première étape', () async {
      expect(
        (await validate(
          AdmissionStepParams(0, fakeAdmission(age: age, reason: '')),
        )).isRight(),
        isTrue,
      );
    });
  }
  test('motif obligatoire à la deuxième étape', () async {
    expect(
      (await validate(
        AdmissionStepParams(1, fakeAdmission(reason: ' ')),
      )).isLeft(),
      isTrue,
    );
    expect(
      (await validate(AdmissionStepParams(1, fakeAdmission()))).isRight(),
      isTrue,
    );
  });
}
