import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/security/password_hasher.dart';

void main() {
  const hasher = PasswordHasher(params: Argon2Params.fastForTests);

  test('vérifie le bon mot de passe et refuse un mauvais', () async {
    final hash = await hasher.hash('Lopitalo2027');
    expect(hash, startsWith(r'$argon2id$v=19$m=64,t=1,p=1$'));
    expect(await hasher.verify('Lopitalo2027', hash), isTrue);
    expect(await hasher.verify('lopitalo2027', hash), isFalse);
  });

  test('deux empreintes du même mot de passe diffèrent (sel)', () async {
    expect(await hasher.hash('abc12345'), isNot(await hasher.hash('abc12345')));
  });

  test('une empreinte mal formée est refusée', () async {
    expect(await hasher.verify('x', 'pas-une-empreinte'), isFalse);
  });
}
