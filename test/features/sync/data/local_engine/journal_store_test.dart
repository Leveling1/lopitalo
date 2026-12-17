import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:lopitalo/core/sync/hlc.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';
import 'package:lopitalo/features/sync/data/local_engine/journal_store.dart';
import 'package:lopitalo/features/sync/data/local_engine/operation_verifier.dart';
import 'sync_test_stack.dart';

Future<SyncOperation> signed(
  SyncTestStack s, {
  String? id,
  String? hlc,
  String? device,
  String? account,
  String? establishment,
  String table = 'establishment_settings',
  String? row,
  String action = 'update',
  Map<String, Object?> changes = const {'value_json': '123'},
  DeviceKeys? keys,
}) async {
  final context = s.t.context.value;
  final op = SyncOperation(
    id: id ?? 'remote-op',
    establishmentId: establishment ?? context.establishmentId,
    hlc: hlc ?? (await s.t.writer.clock()).next().toString(),
    deviceId: device ?? context.deviceId,
    accountId: account ?? context.accountId,
    table: table,
    rowId: row ?? 'missing',
    action: action,
    changes: changes,
    schemaVersion: 2,
    signature: '',
  );
  return SyncOperation.fromJson({
    ...op.toJson(),
    'signature': await (keys ?? s.t.keys).sign(op.bytesToSign),
  });
}

void main() {
  late SyncTestStack s;
  late JournalStore journal;
  late String row;
  setUp(() async {
    s = await SyncTestStack.owner();
    journal = s.engine.journal;
    row =
        (await s.t.manager.db
                .select(s.t.manager.db.establishmentSettings)
                .get())
            .first
            .id;
  });
  tearDown(() async => s.dispose());
  test('vérifie signature et tous les champs signés', () async {
    final op = await signed(s, row: row);
    final verifier = OperationVerifier(
      s.t.manager.db,
      s.t.context.value.establishmentId,
    );
    await verifier.verify(op);
    for (final change in [
      {
        'changes': {'value_json': '999'},
      },
      {'row_id': 'another'},
      {'account_id': 'another'},
      {'signature': 'AA=='},
      {'establishment_id': 'foreign'},
      {'device_id': 'unknown'},
      {'schema_version': 999},
    ]) {
      await expectLater(
        () => verifier.verify(
          SyncOperation.fromJson({...op.toJson(), ...change}),
        ),
        throwsA(anything),
      );
    }
    final impostor = DeviceKeys(MemorySecretStore());
    await impostor.create();
    await expectLater(
      verifier.verify(await signed(s, row: row, keys: impostor)),
      throwsStateError,
    );
  });
  test('refuse révocation, compte désactivé et permission absente', () async {
    final db = s.t.manager.db;
    final op = await signed(s, row: row);
    await db.customStatement(
      "UPDATE devices SET revoked_at='2026-01-01T00:00:00.000Z' WHERE id=?",
      [op.deviceId],
    );
    await expectLater(journal.receive([op]), throwsStateError);
    await db.customStatement('UPDATE devices SET revoked_at=NULL');
    await db.customStatement("UPDATE accounts SET status='disabled'");
    await expectLater(journal.receive([op]), throwsStateError);
    await db.customStatement("UPDATE accounts SET status='active',is_owner=0");
    await db.customStatement(
      "UPDATE role_permissions SET deleted_at='2026-01-01T00:00:00.000Z'",
    );
    await expectLater(journal.receive([op]), throwsStateError);
  });
  test('un examen saisi librement suit le droit de demander', () async {
    final db = s.t.manager.db;
    await db.customStatement('UPDATE accounts SET is_owner=0');
    await db.customStatement(
      "UPDATE role_permissions SET deleted_at='2026-01-01T00:00:00.000Z' "
      "WHERE permission_code='settings.manage'",
    );
    final verifier = OperationVerifier(db, s.t.context.value.establishmentId);
    Future<SyncOperation> type(Map<String, Object?> changes) => signed(
      s,
      table: 'exam_types',
      row: 'examen-fictif',
      action: 'insert',
      changes: changes,
    );
    await verifier.verify(
      await type({'name': 'Examen fictif', 'result_kind': 'text'}),
    );
    // Le catalogue réglé par l'établissement reste protégé.
    await expectLater(
      verifier.verify(
        await type({'name': 'Panel', 'result_kind': 'panel', 'code': 'PF'}),
      ),
      throwsStateError,
    );
    await db.customStatement(
      "UPDATE role_permissions SET deleted_at='2026-01-01T00:00:00.000Z' "
      "WHERE permission_code='lab.request'",
    );
    await expectLater(
      verifier.verify(
        await type({'name': 'Examen fictif', 'result_kind': 'text'}),
      ),
      throwsStateError,
    );
  });
  test('résultat accepté si la demande ne désigne aucun service', () async {
    final db = s.t.manager.db;
    final units = await db.select(db.units).get();
    Future<String> request(String? unit) => s.t.writer.insert('exam_requests', {
      'patient_id': 'patient-fictif',
      'exam_type_id': 'examen-fictif',
      'requested_at': DateTime.utc(2026, 12, 17),
      'performing_unit_id': unit,
    });
    final open = await request(null);
    final elsewhere = await request(units.first.id);
    await db.customStatement('UPDATE accounts SET is_owner=0');
    await db.customStatement("UPDATE roles SET scope='own_units'");
    await db.customStatement('DELETE FROM account_units');
    final verifier = OperationVerifier(db, s.t.context.value.establishmentId);
    Future<SyncOperation> result(String request) => signed(
      s,
      table: 'exam_results',
      row: 'resultat-fictif',
      action: 'insert',
      changes: {'request_id': request, 'conclusion': 'Résultat fictif'},
    );
    await verifier.verify(await result(open));
    await expectLater(
      verifier.verify(await result(elsewhere)),
      throwsStateError,
    );
  });
  test(
    'fusion champ par champ : anciennes versions et doublons inoffensifs',
    () async {
      final old = await signed(
        s,
        row: row,
        id: 'old',
        changes: {'value_json': 'old', 'key': 'renamed'},
      );
      final recent = await signed(
        s,
        row: row,
        id: 'recent',
        changes: {'value_json': 'recent'},
      );
      expect(await journal.receive([recent]), 1);
      expect(await journal.receive([old]), 1);
      expect(await journal.receive([recent]), 0);
      final result = await (s.t.manager.db.select(
        s.t.manager.db.establishmentSettings,
      )..where((r) => r.id.equals(row))).getSingle();
      expect(result.valueJson, 'recent');
      expect(result.key, 'renamed');
      final versions = await (s.t.manager.db.select(
        s.t.manager.db.fieldVersions,
      )..where((v) => v.rowId.equals(row))).get();
      expect(
        versions.singleWhere((v) => v.field == 'value_json').hlc,
        recent.hlc,
      );
      expect(versions.singleWhere((v) => v.field == 'key').hlc, old.hlc);
      expect((await journal.vector())[recent.deviceId], isNot(recent.hlc));
    },
  );
  test('ordre HLC numérique et départage par appareil', () {
    expect(
      const Hlc(5, 65535, 'a').compareTo(const Hlc(6, 0, 'b')),
      lessThan(0),
    );
    expect(const Hlc(6, 0, 'a').compareTo(const Hlc(6, 0, 'b')), lessThan(0));
  });
  test(
    'rollback du lot : ni fusion partielle, ni journal, ni vecteur',
    () async {
      final before = await journal.vector();
      final count = (await journal.missing({})).length;
      final a = await signed(s, row: row, id: 'valid');
      final b = await signed(
        s,
        row: row,
        id: 'bad',
        changes: {'id': 'forbidden'},
      );
      await expectLater(
        journal.receive([a, b], completeSuffix: true),
        throwsStateError,
      );
      expect((await journal.missing({})).length, count);
      expect(await journal.vector(), before);
    },
  );
  test(
    'refuse SQL injecté, horloge future, mauvais nœud et tables privées',
    () async {
      for (final op in [
        await signed(s, row: row, table: 'local_session'),
        await signed(s, row: row, table: 'devices; DROP TABLE ops'),
        await signed(s, row: row, changes: {'value_json"=1;--': 'x'}),
        await signed(
          s,
          row: row,
          hlc: Hlc(
            DateTime.now().add(const Duration(days: 2)).millisecondsSinceEpoch,
            0,
            s.t.context.value.deviceId,
          ).toString(),
        ),
        await signed(
          s,
          row: row,
          hlc: Hlc(
            DateTime.now().millisecondsSinceEpoch,
            0,
            'wrong',
          ).toString(),
        ),
      ]) {
        await expectLater(journal.receive([op]), throwsStateError);
      }
    },
  );
  test(
    'vecteur compare les préfixes et le journal conserve les versions perdantes',
    () async {
      final before = await journal.vector();
      final op = await signed(s, row: row);
      await journal.receive([op], completeSuffix: true);
      expect((await journal.missing(before)).map((o) => o.id), contains(op.id));
      expect(await journal.missing(await journal.vector()), isEmpty);
    },
  );
}
