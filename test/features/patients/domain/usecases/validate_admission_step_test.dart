import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/usecases/validate_admission_step.dart';

import '../../patients_test_stack.dart';

void main() {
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
