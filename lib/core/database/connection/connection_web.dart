import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

/// Navigateur : SQLite compilé en WebAssembly (docs/securite.md §8).
///
/// Il faut placer `sqlite3mc.wasm` (version chiffrée de SQLite, publiée avec
/// le package `sqlite3`) dans `web/`. Le chiffrement avec un stockage durable
/// reste à vérifier par un essai : en attendant, la base est gardée **en
/// mémoire seulement** (mode « poste partagé ») et rien n'est écrit dans le
/// navigateur. Elle disparaît à la fermeture de l'onglet.
Future<QueryExecutor> openEncryptedExecutor(String name, String hexKey) async {
  final sqlite3 = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3mc.wasm'));
  sqlite3.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
  return WasmDatabase.inMemory(
    sqlite3,
    setup: (db) => db.execute("PRAGMA key = '$hexKey';"),
  );
}

Future<void> deleteDatabaseFiles(String name) async {}
