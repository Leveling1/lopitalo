import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secret_store.dart';

/// Chiffrement authentifié du protocole local, indépendant du transport.
class TransitCipher {
  static final _aes = AesGcm.with256bits();
  static const maxBytes = 8 * 1024 * 1024;

  static Future<SecretKey> tokenKey(String token) async =>
      SecretKey((await Sha256().hash(utf8.encode(token))).bytes);

  Future<String> seal(
    Map<String, Object?> payload,
    SecretKey key, {
    required String context,
  }) async {
    final bytes = utf8.encode(jsonEncode(payload));
    if (bytes.length > maxBytes) throw StateError('Paquet trop volumineux.');
    final box = await _aes.encrypt(
      bytes,
      secretKey: key,
      aad: utf8.encode('lopitalo.local.v1:$context'),
    );
    return base64Encode(box.concatenation());
  }

  Future<Map<String, Object?>> open(
    String packet,
    SecretKey key, {
    required String context,
  }) async {
    if (packet.length > maxBytes * 2) {
      throw const FormatException('Paquet trop volumineux.');
    }
    final bytes = await _aes.decrypt(
      SecretBox.fromConcatenation(
        base64Decode(packet),
        nonceLength: 12,
        macLength: 16,
      ),
      secretKey: key,
      aad: utf8.encode('lopitalo.local.v1:$context'),
    );
    return Map<String, Object?>.from(jsonDecode(utf8.decode(bytes)) as Map);
  }

  static Future<Map<String, Object?>> sign(
    Map<String, Object?> body,
    DeviceKeys keys,
  ) async => {
    'body': body,
    'signature': await keys.sign(utf8.encode(jsonEncode(body))),
  };

  static Future<Map<String, Object?>> verify(
    Map<String, Object?> signed,
    String publicKey,
  ) async {
    final body = Map<String, Object?>.from(signed['body'] as Map);
    if (!await DeviceKeys.verify(
      utf8.encode(jsonEncode(body)),
      signatureB64: signed['signature'] as String,
      publicKeyB64: publicKey,
    )) {
      throw StateError('Signature du paquet invalide.');
    }
    return body;
  }
}

/// La clé partagée doit être récupérée par enrôlement, jamais remplacée seule.
class LocalSharingKeyMissing implements Exception {
  const LocalSharingKeyMissing();
}

/// Une clé par établissement, conservée séparément de la clé de la base.
class EstablishmentKeyStore {
  EstablishmentKeyStore(this.store);
  final SecretStore store;
  Future<SecretKey> load(String id) async {
    final value = await store.read('lopitalo.sync.$id');
    if (value == null) throw StateError('Appareil non enrôlé pour le partage.');
    return SecretKey(base64Decode(value));
  }

  Future<SecretKey> create(String id) async {
    final key = await AesGcm.with256bits().newSecretKey();
    await save(id, base64Encode(await key.extractBytes()));
    return key;
  }

  Future<void> destroy(String id) async {
    await store.delete('lopitalo.sync.$id');
    await store.delete('lopitalo.sync.establishment_id');
  }

  Future<void> save(String id, String value) async {
    if (base64Decode(value).length != 32) {
      throw const FormatException('Clé invalide.');
    }
    await store.write('lopitalo.sync.$id', value);
    await store.write('lopitalo.sync.establishment_id', id);
  }
}
