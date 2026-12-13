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
