import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'secret_store.dart';

/// Clé de signature de l'appareil (Ed25519).
///
/// Chaque modification du journal est signée par l'appareil qui l'a faite :
/// un téléphone qui ne fait que relayer ne peut pas la falsifier
/// (docs/securite.md §9.1). La clé privée reste dans la puce de sécurité.
class DeviceKeys {
  DeviceKeys(this._store);

  final SecretStore _store;
  static final _algorithm = Ed25519();
  static const _seedKey = 'lopitalo.device_signing_seed';

  SimpleKeyPair? _keyPair;

  /// Crée la paire de clés de l'appareil et renvoie la clé publique (base64).
  Future<String> create() async {
    final keyPair = await _algorithm.newKeyPair();
    final seed = await keyPair.extractPrivateKeyBytes();
    await _store.write(_seedKey, base64.encode(seed));
    _keyPair = keyPair;
    return publicKey();
  }

  Future<bool> exists() async => await _store.read(_seedKey) != null;

  Future<SimpleKeyPair> _load() async {
    final cached = _keyPair;
    if (cached != null) return cached;
    final seed = await _store.read(_seedKey);
    if (seed == null) {
      throw StateError("Cet appareil n'a pas de clé de signature.");
    }
    return _keyPair = await _algorithm.newKeyPairFromSeed(base64.decode(seed));
  }

  Future<String> publicKey() async {
    final key = await (await _load()).extractPublicKey();
    return base64.encode(key.bytes);
  }

  /// Signe [message] ; renvoie la signature en base64.
  Future<String> sign(List<int> message) async {
    final signature = await _algorithm.sign(message, keyPair: await _load());
    return base64.encode(signature.bytes);
  }

  /// Vérifie une signature produite par un appareil de clé [publicKeyB64].
  static Future<bool> verify(
    List<int> message, {
    required String signatureB64,
    required String publicKeyB64,
  }) {
    return _algorithm.verify(
      message,
      signature: Signature(
        base64.decode(signatureB64),
        publicKey: SimplePublicKey(
          base64.decode(publicKeyB64),
          type: KeyPairType.ed25519,
        ),
      ),
    );
  }

  /// Détruit la clé (perte, révocation, trop d'erreurs).
  Future<void> destroy() async {
    _keyPair = null;
    await _store.delete(_seedKey);
    final establishment = await _store.read('lopitalo.sync.establishment_id');
    if (establishment != null) {
      await _store.delete('lopitalo.sync.$establishment');
    }
    await _store.delete('lopitalo.sync.establishment_id');
  }
}
