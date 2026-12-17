import 'dart:io';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/connection/connection_native.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:sqlite3/sqlite3.dart';

const _key = '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';

// Hors de `main` : la fonction part dans un autre isolate avec ce qu'elle voit.
QueryExecutor _executor(File file, String key) =>
    NativeDatabase.createInBackground(
      file,
      setup: (db) => applyEncryptionKey(db, key),
    );

/// La synchronisation d'arrière-plan et l'écran ouvrent la même base : l'un
/// peut trouver la base occupée par l'autre, surtout au démarrage.
void main() {
  late Directory folder;
  late File file;
  late int openings;
  late DatabaseManager manager;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('lopitalo_open_');
    file = File('${folder.path}/base.sqlite');
    openings = 0;
    final secrets = MemorySecretStore();
    await secrets.write('lopitalo.database_key', _key);
    manager = DatabaseManager(
      secrets,
      opener: (key) async {
        openings++;
        return _executor(file, key);
      },
      deleteFiles: (_) async {},
    );
  });
  tearDown(() async {
    await manager.close();
    folder.deleteSync(recursive: true);
  });

  /// Verrou total, comme pendant la réparation du journal après un arrêt
  /// brutal du téléphone : même la lecture est refusée.
  Database lock() {
    final other = sqlite3.open(file.path);
    other
      ..execute("PRAGMA key = '$_key';")
      ..execute('PRAGMA locking_mode = EXCLUSIVE;')
      ..execute('BEGIN EXCLUSIVE');
    return other;
  }

  test('une base occupée un instant est attendue', () async {
    await manager.open();
    await manager.close();
    final other = lock();
    final opening = manager.open();
    await Future<void>.delayed(const Duration(seconds: 1));
    other
      ..execute('COMMIT')
      ..close();
    final db = await opening;
    expect(await db.select(db.accounts).get(), isEmpty);
  });

  test('après un échec, « Réessayer » rouvre vraiment la base', () async {
    // Fichier illisible avec cette clé : l'ouverture échoue.
    file.writeAsBytesSync(List.filled(8192, 7));
    await expectLater(manager.open(), throwsA(anything));
    expect(manager.isOpen, isFalse);
    file.deleteSync();
    final db = await manager.open();
    expect(await db.select(db.accounts).get(), isEmpty);
  });

  test('deux demandes simultanées partagent la même ouverture', () async {
    final both = await Future.wait([manager.open(), manager.open()]);
    expect(identical(both.first, both.last), isTrue);
    expect(openings, 1);
  });
}
