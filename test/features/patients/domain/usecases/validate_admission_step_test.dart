import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/usecases/validate_admission_step.dart';

import '../../patients_test_stack.dart';

void main() {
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
