import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/widgets/forms/countries.dart';
import 'package:phone_input/phone_input_package.dart';

void main() {
  test('la RDC a l\'indicatif +243 et un nom en français', () {
    expect(Countries.dialCode(IsoCode.CD), '+243');
    expect(Countries.name(IsoCode.CD), 'République démocratique du Congo');
  });

  test('les traductions fautives du package sont corrigées', () {
    final names = {for (final c in Countries.all) c.isoCode: c.name};
    expect(names[IsoCode.TG], 'Togo');
    expect(names[IsoCode.TR], 'Turquie');
  });

  test('sans recherche, le pays choisi est en tête', () {
    final list = Countries.search('', selected: IsoCode.CD);
    expect(list.first.isoCode, IsoCode.CD);
    expect(list.length, Countries.all.length);
  });

  test('recherche par nom, sans tenir compte des accents', () {
    final isos = Countries.search(
      'ethi',
      selected: IsoCode.CD,
    ).map((c) => c.isoCode);
    expect(isos, contains(IsoCode.ET));
  });

  test('recherche par indicatif', () {
    final isos = Countries.search(
      '+243',
      selected: IsoCode.FR,
    ).map((c) => c.isoCode);
    expect(isos, [IsoCode.CD]);
  });

  test('aucun résultat', () {
    expect(Countries.search('zzzz', selected: IsoCode.CD), isEmpty);
  });
}
