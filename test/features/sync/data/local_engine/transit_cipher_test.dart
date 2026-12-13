import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:cryptography/cryptography.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:lopitalo/features/sync/data/local_engine/transit_cipher.dart';

void main() {
  test('AES-GCM : confidentialité, nonce unique et aller-retour', () async {
    final cipher = TransitCipher();
    final key = await AesGcm.with256bits().newSecretKey();
    final a = await cipher.seal(
      {'note': 'Fictif confidentiel'},
      key,
      context: 'hospital',
    );
    final b = await cipher.seal(
      {'note': 'Fictif confidentiel'},
      key,
      context: 'hospital',
    );
    expect(a, isNot(b));
    expect(
      utf8.decode(base64Decode(a), allowMalformed: true),
      isNot(contains('confidentiel')),
    );
    expect(await cipher.open(a, key, context: 'hospital'), {
      'note': 'Fictif confidentiel',
    });
  });
  test('refuse mauvaise clé, mauvais contexte et données altérées', () async {
    final cipher = TransitCipher();
    final key = await AesGcm.with256bits().newSecretKey();
    final packet = await cipher.seal({'x': 1}, key, context: 'a');
    await expectLater(
      cipher.open(
        packet,
        await AesGcm.with256bits().newSecretKey(),
        context: 'a',
      ),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
    await expectLater(
      cipher.open(packet, key, context: 'b'),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
    final bytes = base64Decode(packet);
    bytes[15] ^= 1;
    await expectLater(
      cipher.open(base64Encode(bytes), key, context: 'a'),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });
  test('signature Ed25519 épinglée à la clé attendue', () async {
    final a = DeviceKeys(MemorySecretStore());
    await a.create();
    final b = DeviceKeys(MemorySecretStore());
    await b.create();
    final signed = await TransitCipher.sign({'x': 1}, a);
    expect(await TransitCipher.verify(signed, await a.publicKey()), {'x': 1});
    await expectLater(
      TransitCipher.verify(signed, await b.publicKey()),
      throwsStateError,
    );
    (signed['body'] as Map)['x'] = 2;
    await expectLater(
      TransitCipher.verify(signed, await a.publicKey()),
      throwsStateError,
    );
  });
  test(
    'effacer les clés de l’appareil efface aussi la clé de partage',
    () async {
      final secrets = MemorySecretStore();
      final keys = DeviceKeys(secrets);
      await keys.create();
      final store = EstablishmentKeyStore(secrets);
      await store.create('hospital');
      await keys.destroy();
      expect(await keys.exists(), false);
      await expectLater(store.load('hospital'), throwsStateError);
    },
  );
  test('clé persistée par établissement, jamais créée implicitement', () async {
    final store = EstablishmentKeyStore(MemorySecretStore());
    await expectLater(store.load('a'), throwsStateError);
    final key = await store.create('a');
    expect(
      await (await store.load('a')).extractBytes(),
      await key.extractBytes(),
    );
    await expectLater(store.load('b'), throwsStateError);
    await expectLater(store.save('b', 'AA=='), throwsFormatException);
  });
}
