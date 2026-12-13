import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/features/lab/data/repositories/lab_repository_impl.dart';
import '../../../../support/clinic_stack.dart';
import '../../../patients/patients_test_stack.dart';
import '../../lab_test_stack.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/vital_flags.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/usecases/lab_usecases.dart';

const _hb = ResultParam(
  id: 'hb',
  name: 'Hémoglobine',
  value: '',
  unit: 'g/dL',
  normal: '12–17',
  hint: 'Normale 12–17',
  history: [],
  normalLow: 12,
  normalHigh: 17,
  min: 10,
  max: 19,
  range: VitalRange(normalLow: 12, normalHigh: 17),
);

void main() {
  const interpret = InterpretLabInput();

  test(
    'demande libre : noms nettoyés, champs vides ignorés et droits vérifiés',
    () async {
      final stack = await ClinicStack.create();
      addTearDown(stack.dispose);
      await patientsSource(stack).admit(fakeAdmission());
      final source = labSource(stack);
      final request = RequestExams(LabRepositoryImpl(source), stack.current);
      expect(
        (await request(
          const ExamOrder(
            [],
            urgent: false,
            examNames: ['  Examen fictif  ', '  '],
          ),
        )).isRight(),
        isTrue,
      );
      expect(
        (await source.readData()).queue(LabQueueFilter.all).single.exam,
        'Examen fictif',
      );
      final previous = stack.current.value;
      stack.current.value = CurrentAccount(
        accountId: previous.accountId,
        establishmentId: previous.establishmentId,
        permissions: {},
        wholeEstablishment: true,
        unitIds: {},
      );
      expect(
        (await request(
          const ExamOrder([], urgent: false, examNames: ['Interdit']),
        )).isLeft(),
        isTrue,
      );
      expect((await source.readData()).queue(LabQueueFilter.all), hasLength(1));
    },
  );

  test(
    'réponse libre : vide refusé, permission requise, retours à la ligne conservés',
    () async {
      final stack = await ClinicStack.create();
      addTearDown(stack.dispose);
      await patientsSource(stack).admit(fakeAdmission());
      final source = labSource(stack);
      await source.requestExams([], false, examNames: ['Examen fictif']);
      final entry = (await source.readData()).entry!;
      final record = RecordLabResult(LabRepositoryImpl(source), stack.current);
      expect((await record(LabResultInput(entry, '  '))).isLeft(), isTrue);
      final previous = stack.current.value;
      stack.current.value = CurrentAccount(
        accountId: previous.accountId,
        establishmentId: previous.establishmentId,
        permissions: {},
        wholeEstablishment: true,
        unitIds: {},
      );
      expect(
        (await record(LabResultInput(entry, 'Réponse fictive'))).isLeft(),
        isTrue,
      );
      stack.current.value = previous;
      expect(
        (await record(LabResultInput(entry, '  Ligne 1\nLigne 2  '))).isRight(),
        isTrue,
      );
      expect((await source.readData()).result!.text, 'Ligne 1\nLigne 2');
    },
  );

  test(
    'catalogue : casse et espaces, recherche vide ou sans résultat',
    () async {
      const catalog = [
        CatalogExam('Glycémie', id: 'gly'),
        CatalogExam('Créatinine', id: 'crea'),
      ];
      final search = SearchExamCatalog();
      expect((await search((catalog, '  GLYC  '))).getOrElse(() => []), [
        catalog.first,
      ]);
      expect((await search((catalog, ''))).getOrElse(() => []), catalog);
      expect((await search((catalog, 'absent'))).getOrElse(() => []), isEmpty);
    },
  );

  test('valeur basse : en rouge, avec la norme', () {
    final p = interpret(_hb, '11,2');
    expect(p.alert, isTrue);
    expect(p.hint, 'Basse · normale 12–17');
  });

  test('valeur normale, champ vide, texte illisible', () {
    expect(interpret(_hb, '14').alert, isFalse);
    expect(interpret(_hb, '14').hint, 'Normale 12–17');
    expect(interpret(_hb, '').hint, 'Normale 12–17');
    expect(interpret(_hb, 'abc').hint, 'Nombre attendu');
  });
}
