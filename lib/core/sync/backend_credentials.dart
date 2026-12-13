import '../security/device_keys.dart';
import '../security/secret_store.dart';

/// Reçu d'activation lié à la clé locale ; jamais dans le journal partagé.
class BackendCredentials {
  BackendCredentials(this.store, this.keys);
  final SecretStore store;
  final DeviceKeys keys;

  Future<String> _key(String accountId) async =>
      'lopitalo.backend.claim.$accountId.${await keys.publicKey()}';

  Future<void> saveClaim(String accountId, String requestId) async =>
      store.write(await _key(accountId), requestId);

  Future<String?> claim(String accountId) async =>
      store.read(await _key(accountId));
}
