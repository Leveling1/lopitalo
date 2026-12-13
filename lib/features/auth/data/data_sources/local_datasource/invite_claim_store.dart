import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/database/local_writer.dart';

/// Reprise d'une réponse perdue, liée à la clé du téléphone. Un effacement
/// de sécurité détruit cette clé et empêche de réutiliser l'ancien secret.
class InviteClaimStore {
  InviteClaimStore(this.store, this.keys);
  final SecretStore store;
  final DeviceKeys keys;

  Future<String> _key(String code) async {
    if (!await keys.exists()) await keys.create();
    final digest = await Sha256().hash(
      utf8.encode('$code:${await keys.publicKey()}'),
    );
    return 'lopitalo.invite_claim.${base64UrlEncode(digest.bytes)}';
  }

  Future<String> requestId(String code) async {
    final key = await _key(code);
    final existing = await store.read(key);
    if (existing != null) return existing;
    final id = LocalWriter.newId();
    await store.write(key, id);
    return id;
  }

  Future<void> complete(String code) async {
    try {
      await store.delete(await _key(code));
    } on Exception {
      // La session locale est déjà ouverte. La liaison à la clé de l'appareil
      // protège aussi la reprise si le nettoyage du stockage échoue.
    }
  }
}
