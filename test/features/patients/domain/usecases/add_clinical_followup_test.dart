import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import '../../../../support/clinic_stack.dart';
import '../../patients_test_stack.dart';

void main() {
  late ClinicStack s;
  late AddClinicalFollowup add;
  setUp(() async {
    s = await ClinicStack.create();
    add = AddClinicalFollowup(
      PatientsRepositoryImpl(patientsSource(s)),
      s.current,
    );
  });
  tearDown(() => s.dispose());

  test(
    'refuse une correction vide, étrangère ou visant une autre rubrique',
    () async {
      final source = patientsSource(s);
      final id = await source.admit(fakeAdmission());
      await add(
        ClinicalFollowupInput(id, {
          ClinicalSection.diagnosis: 'Diagnostic fictif',
        }),
      );
      final entry = (await source.readData(
        id,
      )).selected!.clinicalHistory.single;
      for (final input in [
        ClinicalFollowupInput(id, {
          ClinicalSection.diagnosis: ' ',
        }, editEntryId: entry.id),
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Texte fictif',
        }, editEntryId: entry.id),
        ClinicalFollowupInput(id, {
          ClinicalSection.diagnosis: 'Texte fictif',
        }, editEntryId: 'inconnu'),
      ]) {
        expect(
          (await add(input)).fold((f) => f, (_) => null),
          isA<ValidationFailure>(),
        );
      }
      final other = await source.admit(fakeAdmission());
      expect(
        (await add(
          ClinicalFollowupInput(other, {
            ClinicalSection.diagnosis: 'Texte fictif',
          }, editEntryId: entry.id),
        )).isLeft(),
        isTrue,
      );
      expect(
        (await source.readData(id)).selected!.clinicalHistory.single.content,
        'Diagnostic fictif',
      );
    },
  );

  test('refuse une saisie vide sans écrire', () async {
    final id = await patientsSource(s).admit(fakeAdmission());
    final result = await add(
      ClinicalFollowupInput(id, {ClinicalSection.subjective: '  '}),
    );
    expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
    expect(
      (await patientsSource(s).readData(id)).selected!.clinicalHistory,
      isEmpty,
    );
  });

  test('refuse un compte sans droit de transmission', () async {
    final id = await patientsSource(s).admit(fakeAdmission());
    final me = s.current.value;
    s.current.value = CurrentAccount(
      accountId: me.accountId,
      establishmentId: me.establishmentId,
      permissions: const {},
      wholeEstablishment: true,
      unitIds: const {},
    );
    final result = await add(
      ClinicalFollowupInput(id, {
        ClinicalSection.diagnosis: 'Observation fictive',
      }),
    );
    expect(result.fold((f) => f, (_) => null), isA<PermissionFailure>());
    expect(
      (await patientsSource(s).readData(id)).selected!.clinicalHistory,
      isEmpty,
    );
  });

  test(
    'ajoute une observation hors ligne et refuse un séjour terminé',
    () async {
      final source = patientsSource(s);
      final id = await source.admit(fakeAdmission());
      final input = ClinicalFollowupInput(id, {
        ClinicalSection.monitoring: 'Observation fictive',
      });
      expect((await add(input)).isRight(), isTrue);
      expect(
        (await source.readData(id)).selected!.clinicalSummary.single.content,
        'Observation fictive',
      );
      await source.discharge(id, 'Sorti');
      expect(
        (await add(input)).fold((f) => f, (_) => null),
        isA<ValidationFailure>(),
      );
    },
  );
  test(
    'change uniquement le statut et conserve une trace datée sans doublon',
    () async {
      final source = patientsSource(s);
      final id = await source.admit(fakeAdmission());
      final file = (await source.readData(id)).selected!;
      final level = file.priorityLevels.firstWhere(
        (l) => l.id != file.priorityId,
      );
      final input = ClinicalFollowupInput(id, {}, priorityId: level.id);
      expect((await add(input)).isRight(), isTrue);
      final changed = (await source.readData(id)).selected!;
      expect(changed.priority, level.label);
      expect(changed.clinicalHistory.single.section, ClinicalSection.priority);
      expect(changed.clinicalHistory.single.content, contains(level.label));
      expect(changed.clinicalHistory.single.meta, isNotEmpty);
      expect((await add(input)).isRight(), isTrue);
      expect(
        (await source.readData(id)).selected!.clinicalHistory,
        hasLength(1),
      );
    },
  );

  test('un statut inconnu ne laisse aucune observation partielle', () async {
    final source = patientsSource(s);
    final id = await source.admit(fakeAdmission());
    final result = await add(
      ClinicalFollowupInput(id, {
        ClinicalSection.diagnosis: 'Texte fictif',
      }, priorityId: 'inconnu'),
    );
    expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
    expect((await source.readData(id)).selected!.clinicalHistory, isEmpty);
  });
}
