import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/// Android, iOS et ordinateur : fichier SQLite chiffré par
/// SQLite3MultipleCiphers (docs/securite.md §7.1).
Future<QueryExecutor> openEncryptedExecutor(String name, String hexKey) async {
  final file = await _file(name);
  return NativeDatabase.createInBackground(
    file,
    setup: (db) => applyEncryptionKey(db, hexKey),
  );
}

/// Applique la clé avant toute lecture. Refuse d'ouvrir une base en clair :
/// si SQLite3MultipleCiphers n'est pas chargé, Dart pourrait se rabattre sans
/// bruit sur le SQLite du système, qui ne chiffre pas.
void applyEncryptionKey(Database db, String hexKey) {
  if (db.select('PRAGMA cipher;').isEmpty) {
    throw StateError('SQLite sans chiffrement : ouverture refusée.');
  }
  db.execute("PRAGMA key = '$hexKey';");
  // La synchronisation d'arrière-plan ouvre la même base : attendre son tour
  // au lieu d'échouer tout de suite avec « database is locked ».
  db.execute('PRAGMA busy_timeout = 10000;');
  // Lève une erreur tout de suite si la clé est fausse.
  db.select('SELECT count(*) FROM sqlite_master;');
  db.execute('PRAGMA journal_mode = WAL;');
}

Future<void> deleteDatabaseFiles(String name) async {
  final file = await _file(name);
  for (final path in [file.path, '${file.path}-wal', '${file.path}-shm']) {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}

Future<File> _file(String name) async {
  // Dossier privé de l'application, jamais partagé.
  final dir = await getApplicationSupportDirectory();
  return File('${dir.path}${Platform.pathSeparator}$name.sqlite');
}
