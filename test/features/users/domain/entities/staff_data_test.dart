import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';

void main() {
  test(
    'le message partagé contient le code, l’identifiant et la marche à suivre',
    () {
      final issued = IssuedCode(
        accountId: 'compte-fictif',
        name: 'Testeur Fictif Paul',
        firstName: 'Paul',
        establishmentCode: 'TST42',
        code: 'K7M4QX',
        expiresAt: DateTime(2027, 1, 21),
        validity: 'Valable 7 jours',
        validityDetail: "jusqu'au 21/01 · usage unique",
      );
      final message = issued.shareMessage;
      expect(message, startsWith('Bonjour Paul,'));
      expect(message, contains('K7M 4QX'));
      expect(message, contains("jusqu'au 21/01 · usage unique"));
      expect(message, contains('identifiant : TESTEUR FICTIF PAUL'));
      expect(message, contains("code de l'établissement : TST42"));
      expect(message, contains('« Je travaille dans un établissement »'));
    },
  );
}
