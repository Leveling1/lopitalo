import 'dart:io';

import 'package:drift/native.dart';
import 'package:lopitalo/core/database/connection/connection_native.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secret_store.dart';

/// Base chiffrée en mémoire et writer prêts à l'emploi pour les tests.
class TestDatabase {
  TestDatabase._(
    this.secrets,
    this.manager,
    this.keys,
    this.context,
    this.writer,
    this.file,
  );

  final MemorySecretStore secrets;
  final DatabaseManager manager;
  final DeviceKeys keys;
  final DeviceContextHolder context;
  final LocalWriter writer;
  final File file;

  static Future<TestDatabase> create({
    String establishmentId = 'etab-1',
    String deviceId = 'device-1',
    String? accountId = 'account-1',
  }) async {
    final secrets = MemorySecretStore();
    // Une base en mémoire ne peut pas être chiffrée : fichier temporaire.
    final dir = Directory.systemTemp.createTempSync('lopitalo_test_');
    final file = File('${dir.path}/test.sqlite');
    final manager = DatabaseManager(
      secrets,
      opener: (key) async =>
          NativeDatabase(file, setup: (db) => applyEncryptionKey(db, key)),
      deleteFiles: (_) async {
        if (file.existsSync()) file.deleteSync();
      },
    );
    await manager.open();
    final keys = DeviceKeys(secrets);
    await keys.create();
    final context = DeviceContextHolder()
      ..value = DeviceContext(
        establishmentId: establishmentId,
        deviceId: deviceId,
        deviceCode: 'A3',
        accountId: accountId,
      );
    final writer = LocalWriter(manager, keys, context);
    return TestDatabase._(secrets, manager, keys, context, writer, file);
  }

  Future<void> dispose() async {
    await manager.close();
    if (file.parent.existsSync()) file.parent.deleteSync(recursive: true);
  }
}
