import 'dart:convert';
import 'package:cryptography/cryptography.dart' hide SecureRandom;
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secure_random.dart';
import 'operation_verifier.dart';
import 'transit_cipher.dart';

/// L'autre téléphone ne connaît pas encore celui-ci (ou l'inverse).
class PeerUnknown implements Exception {
  const PeerUnknown();
}

/// Met deux téléphones **déjà reconnus** de l'établissement d'accord sur la clé
/// de partage, sans QR et sans internet.
///
/// Un téléphone activé en ligne n'a jamais reçu cette clé. Chacun prouve ici
/// son identité avec la clé de son appareil, déjà présente dans `devices` chez
/// l'autre ; la clé de partage passe dans un secret éphémère (X25519) connu
/// d'eux seuls. Un appareil inconnu, révoqué ou d'un compte suspendu est
/// refusé. Si les deux téléphones ont déjà des clés différentes, la plus petite
/// est gardée : tous les téléphones finissent avec la même.
class KeyAgreement {
  KeyAgreement({
    required this.manager,
    required this.context,
    required this.keys,
    required this.keyStore,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  final DatabaseManager manager;
  final DeviceContextHolder context;
  final DeviceKeys keys;
  final EstablishmentKeyStore keyStore;
  final DateTime Function() now;

  static final _exchange = X25519();
  static final _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  static const _validity = Duration(minutes: 5);
  static const _unknown = 'unknown_device';
  final _cipher = TransitCipher();

  /// Accords commencés par un pair, en attente de sa confirmation.
  final _pending = <String, _Pending>{};

  String get _id => context.value.establishmentId;

  /// Côté qui commence. [send] porte un message au pair et rend sa réponse.
  /// Rend vrai si la clé de ce téléphone a changé.
  Future<bool> agree(Future<String> Function(String packet) send) async {
    await _self();
    final pair = await _exchange.newKeyPair();
    final nonce = SecureRandom.hex(24);
    final reply = await send(
      await _sign('hello', nonce, {'ephemeral': await _public(pair)}),
    );
    final raw = jsonDecode(reply) as Map;
    if (raw['error'] == _unknown) throw const PeerUnknown();
    final body = await _verify(raw, 'offer');
    if (body['nonce'] != nonce) throw StateError('Réponse d’un autre échange.');
    final secret = await _secret(pair, body['ephemeral'] as String, nonce);
    final theirs = await _open(body['key'] as String, secret, 'offer');
    final (kept, changed) = await _keep(theirs);
    await send(
      await _sign('confirm', nonce, {
        'key': await _seal(kept, secret, 'confirm'),
      }),
    );
    return changed;
  }

  /// Côté qui répond. [onChanged] : la clé de ce téléphone a été remplacée.
  Future<String> respond(
    String packet, {
    required void Function() onChanged,
  }) async {
    await _self();
    final raw = jsonDecode(packet) as Map;
    final purpose = (raw['body'] as Map)['purpose'];
    final Map<String, Object?> body;
    try {
      body = await _verify(raw, purpose == 'confirm' ? 'confirm' : 'hello');
    } on PeerUnknown {
      return jsonEncode({'error': _unknown});
    }
    final nonce = body['nonce'] as String;
    final device = body['device'] as String;
    _pending.removeWhere((_, p) => p.at.add(_validity).isBefore(now()));
    if (purpose == 'confirm') {
      final pending = _pending.remove(nonce);
      if (pending == null || pending.device != device) {
        throw StateError('Accord inconnu.');
      }
      final kept = await _open(
        body['key'] as String,
        pending.secret,
        'confirm',
      );
      if ((await _keep(kept)).$2) onChanged();
      return jsonEncode({'ok': true});
    }
    if (nonce.length != 48 ||
        _pending.containsKey(nonce) ||
        _pending.length >= 64) {
      throw StateError('Demande d’accord invalide.');
    }
    final pair = await _exchange.newKeyPair();
    final secret = await _secret(pair, body['ephemeral'] as String, nonce);
    final mine = await _mine() ?? await keyStore.create(_id);
    _pending[nonce] = _Pending(device, secret, now());
    return _sign('offer', nonce, {
      'ephemeral': await _public(pair),
      'key': await _seal(
        base64Encode(await mine.extractBytes()),
        secret,
        'offer',
      ),
    });
  }

  Future<void> _self() async {
    await OperationVerifier(manager.db, _id).device(context.value.deviceId);
  }

  Future<SecretKey?> _mine() async {
    try {
      return await keyStore.load(_id);
    } on StateError {
      return null;
    }
  }

  /// Garde la plus petite des deux clés ; rend la clé gardée.
  Future<(String, bool)> _keep(String theirs) async {
    if (base64Decode(theirs).length != 32) {
      throw const FormatException('Clé invalide.');
    }
    final own = await _mine();
    final mine = own == null ? null : base64Encode(await own.extractBytes());
    if (mine != null && mine.compareTo(theirs) <= 0) return (mine, false);
    await keyStore.save(_id, theirs);
    return (theirs, true);
  }

  Future<String> _sign(
    String purpose,
    String nonce,
    Map<String, Object?> values,
  ) async => jsonEncode(
    await TransitCipher.sign({
      'v': 1,
      'purpose': purpose,
      'establishment': _id,
      'device': context.value.deviceId,
      'nonce': nonce,
      'at': now().millisecondsSinceEpoch,
      ...values,
    }, keys),
  );

  Future<Map<String, Object?>> _verify(Map raw, String purpose) async {
    final claimed = Map<String, Object?>.from(raw['body'] as Map);
    if (claimed['establishment'] != _id ||
        claimed['device'] == context.value.deviceId) {
      throw StateError('Téléphone d’un autre établissement.');
    }
    final String publicKey;
    try {
      publicKey = (await OperationVerifier(
        manager.db,
        _id,
      ).device(claimed['device'] as String)).publicKey;
    } on StateError {
      throw const PeerUnknown();
    }
    final body = await TransitCipher.verify(
      Map<String, Object?>.from(raw),
      publicKey,
    );
    final age = (body['at'] as int) - now().millisecondsSinceEpoch;
    if (body['v'] != 1 ||
        body['purpose'] != purpose ||
        age.abs() > _validity.inMilliseconds) {
      throw StateError('Message d’accord expiré ou inattendu.');
    }
    return body;
  }

  Future<String> _public(SimpleKeyPair pair) async =>
      base64Encode((await pair.extractPublicKey()).bytes);

  Future<SecretKey> _secret(
    SimpleKeyPair pair,
    String remote,
    String nonce,
  ) async => _hkdf.deriveKey(
    secretKey: await _exchange.sharedSecretKey(
      keyPair: pair,
      remotePublicKey: SimplePublicKey(
        base64Decode(remote),
        type: KeyPairType.x25519,
      ),
    ),
    nonce: utf8.encode(nonce),
    info: utf8.encode('lopitalo.key.v1:$_id'),
  );

  Future<String> _seal(String key, SecretKey secret, String step) =>
      _cipher.seal({'key': key}, secret, context: 'key:$step:$_id');

  Future<String> _open(String sealed, SecretKey secret, String step) async =>
      (await _cipher.open(sealed, secret, context: 'key:$step:$_id'))['key']
          as String;
}

class _Pending {
  const _Pending(this.device, this.secret, this.at);
  final String device;
  final SecretKey secret;
  final DateTime at;
}
