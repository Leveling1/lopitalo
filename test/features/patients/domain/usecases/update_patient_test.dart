import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import '../../../../support/clinic_stack.dart';
import '../../patients_test_stack.dart';

void main() {
  late ClinicStack s;
  late UpdatePatient update;
  late String id;
  setUp(() async {
    s = await ClinicStack.create();
    final source = patientsSource(s);
    id = await source.admit(fakeAdmission());
    update = UpdatePatient(PatientsRepositoryImpl(source), s.current);
  });
  tearDown(() => s.dispose());

  PatientEditInput input({String age = '34', String lastName = 'Fictif'}) =>
      PatientEditInput(
        admissionId: id,
        lastName: lastName,
        firstName: 'Exemple',
        sex: 1,
        age: age,
        contactPhone: '+243810000000',
        reason: 'Motif fictif corrigé',
      );

  test(
    'corrige hors ligne sans changer le séjour ni la date de naissance exacte',
    () async {
      final db = s.t.manager.db;
      final before = (await db.select(db.patients).get()).single;
      final exact = DateTime.utc(DateTime.now().year - 34, 1, 1);
      await s.t.writer.update('patients', before.id, {
        'birth_date': exact,
        'birth_date_estimated': false,
      });
      expect((await update(input())).isRight(), isTrue);
      final patient = (await db.select(db.patients).get()).single;
      final admission = (await db.select(db.admissions).get()).single;
      expect(patient.id, before.id);
      expect(patient.lastName, 'Fictif');
      expect(patient.sex, 'F');
      expect(patient.contactPhone, '+243810000000');
      expect(patient.birthDate, exact);
      expect(patient.birthDateEstimated, isFalse);
      expect(admission.id, id);
      expect(admission.reason, 'Motif fictif corrigé');
      expect(
        (await patientsSource(s).readData(id)).selected!.name,
        'Fictif Exemple',
      );
    },
  );

  test(
    'âge modifié devient une date estimée et le téléphone peut être effacé',
    () async {
      expect((await update(input(age: '42'))).isRight(), isTrue);
      final db = s.t.manager.db;
      final patient = (await db.select(db.patients).get()).single;
      expect(patient.birthDate!.year, DateTime.now().year - 42);
      expect(patient.birthDateEstimated, isTrue);
      final file = (await patientsSource(s).readData(id)).selected!;
      final previous = file.editInput!;
      expect(
        (await update(
          PatientEditInput(
            admissionId: id,
            lastName: previous.lastName,
            firstName: previous.firstName,
            sex: previous.sex,
            age: previous.age,
            contactPhone: null,
            reason: previous.reason,
          ),
        )).isRight(),
        isTrue,
      );
      expect((await db.select(db.patients).get()).single.contactPhone, isNull);
    },
  );

  test('valide avant toute écriture et refuse un séjour terminé', () async {
    final result = await update(input(age: '131'));
    expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
    expect(
      (await patientsSource(s).readData(id)).selected!.name,
      'Testeur Paul',
    );
    await patientsSource(s).discharge(id, 'Sorti');
    expect(
      (await update(input())).fold((f) => f, (_) => null),
      isA<ValidationFailure>(),
    );
  });

  test('refuse un compte sans permission de modification', () async {
    final me = s.current.value;
    s.current.value = CurrentAccount(
      accountId: me.accountId,
      establishmentId: me.establishmentId,
      permissions: const {},
      wholeEstablishment: true,
      unitIds: const {},
    );
    expect(
      (await update(input())).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
  });
}
