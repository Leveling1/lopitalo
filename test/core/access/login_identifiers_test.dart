import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/establishment_code.dart';
import 'package:lopitalo/core/access/login_name.dart';

void main() {
  const id = '00000000-0000-0000-0000-000000000001';

  test('le code de l’établissement est stable, court et lisible', () {
    final code = EstablishmentCode.of(id);
    expect(code, EstablishmentCode.of(id));
    expect(code, matches(RegExp(r'^[A-HJKMNP-Z2-9]{5}$')));
    expect(
      EstablishmentCode.of('00000000-0000-0000-0000-000000000002'),
      isNot(code),
    );
    expect(
      EstablishmentCode.matches(
        ' ${code.substring(0, 2)}-${code.substring(2)} '.toLowerCase(),
        id,
      ),
      isTrue,
    );
    expect(EstablishmentCode.matches('', id), isFalse);
  });

  test('identifiant : NOM POSTNOM PRÉNOM, postnom facultatif', () {
    expect(
      LoginName.of(
        lastName: ' Fictif ',
        middleName: 'wa  Test',
        firstName: 'Élodie',
      ),
      'FICTIF WA TEST ÉLODIE',
    );
    expect(
      LoginName.of(lastName: 'Fictif', middleName: ' ', firstName: 'Paul'),
      'FICTIF PAUL',
    );
  });

  test('comparaison tolérante à la saisie, pas à l’ordre', () {
    bool same(String typed) => LoginName.matches(
      typed,
      lastName: "N'Fictif",
      middleName: 'Wa Test',
      firstName: 'Jean-Élie',
    );
    expect(same("N'FICTIF WA TEST JEAN-ÉLIE"), isTrue);
    expect(same('nfictif  wa test jean elie'), isTrue);
    expect(same('nfictif jean elie'), isTrue);
    expect(same('jean elie nfictif'), isFalse);
    expect(same('nfictif'), isFalse);
    expect(same('  '), isFalse);
  });
}
