import 'package:drift/drift.dart';

import '../security/secret_store.dart';
import '../security/secure_random.dart';
import 'app_database.dart';
import 'connection/connection.dart' as connection;

/// Ouvre une base à partir de sa clé (remplaçable dans les tests).
typedef DatabaseOpener = Future<QueryExecutor> Function(String hexKey);

/// Cycle de vie de la base locale chiffrée.
///
/// La clé (256 bits, tirée au hasard) est créée avec la base et rangée dans la
/// puce de sécurité. **Détruire la clé rend la base illisible sur-le-champ**
/// (docs/securite.md §7.2).
class DatabaseManager {
  DatabaseManager(
    this._secrets, {
    DatabaseOpener? opener,
    Future<void> Function(String name)? deleteFiles,
    String? name,
  }) : _name = name ?? _defaultName,
       _opener = opener,
       _deleteFiles = deleteFiles ?? connection.deleteDatabaseFiles;

  final SecretStore _secrets;
  final String _name;
  final DatabaseOpener? _opener;
  final Future<void> Function(String name) _deleteFiles;

  static const _defaultName = 'lopitalo';
  static const _keyName = 'lopitalo.database_key';

  AppDatabase? _db;
  Future<AppDatabase>? _opening;

  bool get isOpen => _db != null;

  AppDatabase get db =>
      _db ?? (throw StateError("La base locale n'est pas ouverte."));

  /// Une base existe sur cet appareil (sa clé est présente).
  Future<bool> exists() async => await _secrets.read(_keyName) != null;

  /// Ouvre la base, ou la crée avec une nouvelle clé. Deux demandes en même
  /// temps partagent la même ouverture.
  Future<AppDatabase> open() async {
    final current = _db;
    if (current != null) return current;
    return _opening ??= _open().whenComplete(() => _opening = null);
  }

  Future<AppDatabase> _open() async {
    var key = await _secrets.read(_keyName);
    if (key == null) {
      // Un ancien fichier sans clé est illisible : on repart de zéro.
      await _deleteFiles(_name);
      key = SecureRandom.hex(32);
      await _secrets.write(_keyName, key);
    }
    final executor =
        await (_opener?.call(key) ??
            connection.openEncryptedExecutor(_name, key));
    final db = AppDatabase(executor);
    // drift n'ouvre le fichier qu'à la première requête, et garde pour
    // toujours l'erreur d'une ouverture ratée : on vérifie ici, et on jette la
    // base en cas d'échec pour que « Réessayer » reparte de zéro.
    try {
      await db.customSelect('SELECT 1').get();
    } catch (_) {
      await db.close().catchError((_) {});
      rethrow;
    }
    return _db = db;
  }

  Future<void> close() async {
    final opening = _opening;
    if (opening != null) {
      try {
        await opening;
      } catch (_) {
        // Ouverture ratée : rien à fermer.
      }
    }
    await _db?.close();
    _db = null;
  }

  /// Efface tout : la clé d'abord (la base devient illisible), puis les
  /// fichiers.
  Future<void> destroy() async {
    await _secrets.delete(_keyName);
    await close();
    await _deleteFiles(_name);
  }
}
