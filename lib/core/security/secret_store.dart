import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Petits secrets de l'appareil : clé de la base, clé de signature.
///
/// Voir docs/securite.md §7.2. Les valeurs restent dans la puce de sécurité du
/// téléphone (Keystore d'Android, Keychain d'iOS), ne partent dans aucune
/// sauvegarde et ne passent pas sur un autre appareil.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Implémentation du téléphone, avec `flutter_secure_storage`.
class DeviceSecretStore implements SecretStore {
  DeviceSecretStore()
    : _storage = const FlutterSecureStorage(
        // Par défaut, le plugin efface tout à la première erreur de lecture :
        // un incident passager du Keystore déconnecterait la personne et
        // rendrait la base illisible. Ici, l'erreur remonte et on réessaie.
        aOptions: AndroidOptions(resetOnError: false),
        // Lisible dès que le téléphone a été déverrouillé une fois après son
        // démarrage (synchronisation et rappels en arrière-plan), et jamais
        // sur un autre appareil.
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
      );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Implémentation en mémoire, pour les tests.
class MemorySecretStore implements SecretStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
