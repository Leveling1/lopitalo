import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';

import 'test_database.dart';

void main() {
  late TestDatabase t;

  setUp(() async => t = await TestDatabase.create());
  tearDown(() async => t.dispose());

  test('la base est chiffrée', () async {
    await t.writer.insert('units', {'kind': 'care', 'name': 'Chirurgie'});
    await t.manager.close();
    final bytes = t.file.readAsBytesSync();
    // Un fichier SQLite en clair commence par « SQLite format 3 ».
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(bytes).contains('Chirurgie'), isFalse);
  });

  test(
    "insert écrit la ligne avec l'établissement et signe le journal",
    () async {
      final id = await t.writer.insert('units', {
        'kind': 'care',
        'name': 'Chirurgie',
      });
      final db = t.manager.db;
      final unit = await (db.select(
        db.units,
      )..where((u) => u.id.equals(id))).getSingle();
      expect(unit.establishmentId, 'etab-1');
      expect(unit.deviceId, 'device-1');
      expect(unit.createdBy, 'account-1');

      final op = await db.select(db.ops).getSingle();
      expect(op.targetTable, 'units');
      expect(op.action, SyncOperation.actionInsert);
      expect(jsonDecode(op.changesJson)['name'], 'Chirurgie');
      final signed = SyncOperation.signedBytes(
        id: op.id,
        establishmentId: op.establishmentId,
        hlc: op.hlc,
        deviceId: op.deviceId,
        accountId: op.accountId,
        table: op.targetTable,
        rowId: op.rowId,
        action: op.action,
        changesJson: op.changesJson,
        schemaVersion: op.schemaVersion,
      );
      expect(
        await DeviceKeys.verify(
          signed,
          signatureB64: op.signature,
          publicKeyB64: await t.keys.publicKey(),
        ),
        isTrue,
      );
    },
  );

  test(
    "on ne peut pas choisir l'établissement ni écrire une colonne inconnue",
    () {
      expect(
        () => t.writer.insert('units', {
          'kind': 'care',
          'name': 'X',
          'establishment_id': 'autre',
        }),
        throwsArgumentError,
      );
      expect(() => t.writer.insert('units', {'nope': 1}), throwsArgumentError);
      expect(() => t.writer.insert('ops', {}), throwsArgumentError);
    },
  );

  test('update et delete avancent l\'horloge et gardent la ligne', () async {
    final id = await t.writer.insert('units', {
      'kind': 'care',
      'name': 'Chirurgie',
    });
    await t.writer.update('units', id, {'name': 'Chirurgie générale'});
    await t.writer.delete('units', id);
    final db = t.manager.db;
    final unit = await (db.select(
      db.units,
    )..where((u) => u.id.equals(id))).getSingle();
    expect(unit.name, 'Chirurgie générale');
    expect(unit.deletedAt, isNotNull);
    final ops = await (db.select(
      db.ops,
    )..orderBy([(o) => OrderingTerm.asc(o.hlc)])).get();
    expect(ops.map((o) => o.action), ['insert', 'update', 'delete']);
    expect(ops[0].hlc.compareTo(ops[1].hlc), lessThan(0));
    expect(ops[1].hlc.compareTo(ops[2].hlc), lessThan(0));
  });

  test("une ligne d'un autre établissement n'est pas modifiable", () async {
    final id = await t.writer.insert('units', {'kind': 'care', 'name': 'A'});
    t.context.value = const DeviceContext(
      establishmentId: 'etab-2',
      deviceId: 'device-1',
      deviceCode: 'A3',
    );
    expect(() => t.writer.update('units', id, {'name': 'B'}), throwsStateError);
  });

  test('les tables en ajout seul refusent les modifications', () async {
    final id = await t.writer.insert('clinical_notes', {
      'patient_id': 'p',
      'kind': 'transmission',
      'content': 'RAS',
      'written_at': DateTime.utc(2027),
    });
    expect(
      () => t.writer.update('clinical_notes', id, {'content': 'x'}),
      throwsStateError,
    );
  });

  test('destroy rend la base illisible', () async {
    await t.manager.destroy();
    expect(await t.manager.exists(), isFalse);
  });
  test(
    'restore garde la ligne et journalise la remise à zéro de deleted_at',
    () async {
      final id = await t.writer.insert('roles', {
        'name': 'Rôle fictif',
        'scope': 'own_units',
      });
      await t.writer.delete('roles', id);
      await t.writer.restore('roles', id);
      final db = t.manager.db;
      final role = await db.select(db.roles).getSingle();
      expect(role.id, id);
      expect(role.deletedAt, isNull);
      final op = (await (db.select(
        db.ops,
      )..orderBy([(o) => OrderingTerm.asc(o.hlc)])).get()).last;
      expect(op.action, 'update');
      expect(jsonDecode(op.changesJson), {'deleted_at': null});
      expect(op.signature, isNotEmpty);
    },
  );
  test(
    'restore refuse les autres établissements, les tables locales et en ajout seul',
    () async {
      final id = await t.writer.insert('roles', {
        'name': 'Rôle fictif',
        'scope': 'own_units',
      });
      t.context.value = const DeviceContext(
        establishmentId: 'autre',
        deviceId: 'device-1',
        deviceCode: 'A3',
      );
      await expectLater(t.writer.restore('roles', id), throwsStateError);
      await expectLater(
        t.writer.restore('clinical_notes', 'absent'),
        throwsStateError,
      );
      await expectLater(
        t.writer.restore('local_session', '0'),
        throwsArgumentError,
      );
    },
  );
}
