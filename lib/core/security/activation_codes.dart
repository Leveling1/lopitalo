import 'dart:convert';

import 'package:cryptography/cryptography.dart' hide SecureRandom;

import 'secure_random.dart';

/// Codes d'activation des comptes du personnel (docs/securite.md §4.2).
///
/// Six caractères lisibles, valables 7 jours, à usage unique. Seule leur
/// empreinte (SHA-256 salée) est gardée : le code ne vit que le temps d'être
/// recopié, la base est chiffrée et les essais sont freinés. Un hachage rapide
/// permet de retrouver le compte avec le code seul, comme sur la maquette.
abstract final class ActivationCodes {
  static const length = 6;
  static const _prefix = 'sha256';
  static const _separator = r'$';

  static String generate() => SecureRandom.readableCode(length);

  /// Majuscules, sans espaces.
  static String normalize(String code) =>
      code.replaceAll(RegExp(r'\s'), '').toUpperCase();

  static Future<String> hash(String code) async {
    final salt = base64Url.encode(SecureRandom.bytes(12)).replaceAll('=', '');
    final digest = await _digest(salt, normalize(code));
    return [_prefix, salt, digest].join(_separator);
  }

  static Future<bool> verify(String code, String stored) async {
    final parts = stored.split(_separator);
    if (parts.length != 3 || parts[0] != _prefix) return false;
    final digest = await _digest(parts[1], normalize(code));
    // Comparaison en temps constant.
    if (digest.length != parts[2].length) return false;
    var diff = 0;
    for (var i = 0; i < digest.length; i++) {
      diff |= digest.codeUnitAt(i) ^ parts[2].codeUnitAt(i);
    }
    return diff == 0;
  }

  static Future<String> _digest(String salt, String code) async {
    final hash = await Sha256().hash(utf8.encode('$salt:$code'));
    return base64Url.encode(hash.bytes).replaceAll('=', '');
  }
}
