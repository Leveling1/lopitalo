import 'dart:convert';

import 'package:cryptography/cryptography.dart' hide SecureRandom;
import 'package:flutter/foundation.dart';

import 'secure_random.dart';

/// Réglages d'Argon2id.
class Argon2Params {
  const Argon2Params({
    required this.memoryKib,
    required this.iterations,
    required this.parallelism,
  });

  final int memoryKib;
  final int iterations;
  final int parallelism;

  /// Valeurs recommandées par l'OWASP. À mesurer sur les téléphones de
  /// l'hôpital (docs/securite.md §4.3 et §15).
  static const standard = Argon2Params(
    memoryKib: 19456,
    iterations: 2,
    parallelism: 1,
  );

  /// Pour les tests seulement : rapide, sans valeur de sécurité.
  static const fastForTests = Argon2Params(
    memoryKib: 64,
    iterations: 1,
    parallelism: 1,
  );
}

/// Empreintes Argon2id des mots de passe et des codes d'activation.
///
/// Format PHC : `$argon2id$v=19$m=19456,t=2,p=1$<sel>$<empreinte>`. Les réglages
/// sont dans l'empreinte : on peut les changer sans casser les anciennes.
/// Le calcul est lourd : il se fait hors du fil de l'interface.
class PasswordHasher {
  const PasswordHasher({this.params = Argon2Params.standard});

  final Argon2Params params;

  static const _saltLength = 16;
  static const _hashLength = 32;

  Future<String> hash(String secret) async {
    final salt = SecureRandom.bytes(_saltLength);
    final digest = await compute(
      _derive,
      _DeriveRequest(secret, salt, params, _hashLength),
    );
    return '\$argon2id\$v=19\$m=${params.memoryKib},t=${params.iterations},'
        'p=${params.parallelism}\$${_b64(salt)}\$${_b64(digest)}';
  }

  /// Vérifie [secret] contre une empreinte produite par [hash].
  Future<bool> verify(String secret, String encoded) async {
    final parts = encoded.split('\$');
    // ['', 'argon2id', 'v=19', 'm=..,t=..,p=..', sel, empreinte]
    if (parts.length != 6 || parts[1] != 'argon2id') return false;
    final settings = {
      for (final kv in parts[3].split(','))
        kv.split('=')[0]: int.parse(kv.split('=')[1]),
    };
    final salt = _unb64(parts[4]);
    final expected = _unb64(parts[5]);
    final actual = await compute(
      _derive,
      _DeriveRequest(
        secret,
        salt,
        Argon2Params(
          memoryKib: settings['m']!,
          iterations: settings['t']!,
          parallelism: settings['p']!,
        ),
        expected.length,
      ),
    );
    return _constantTimeEquals(actual, expected);
  }

  static Future<List<int>> _derive(_DeriveRequest request) async {
    final algorithm = Argon2id(
      parallelism: request.params.parallelism,
      memory: request.params.memoryKib,
      iterations: request.params.iterations,
      hashLength: request.length,
    );
    final key = await algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(request.secret)),
      nonce: request.salt,
    );
    return key.extractBytes();
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static String _b64(List<int> bytes) =>
      base64.encode(bytes).replaceAll('=', '');

  static List<int> _unb64(String value) =>
      base64.decode(value.padRight((value.length + 3) ~/ 4 * 4, '='));
}

class _DeriveRequest {
  const _DeriveRequest(this.secret, this.salt, this.params, this.length);

  final String secret;
  final List<int> salt;
  final Argon2Params params;
  final int length;
}
