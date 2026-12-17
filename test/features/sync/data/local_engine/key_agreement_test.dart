import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';

import 'package:lopitalo/features/sync/data/local_engine/journal_store.dart';
import 'package:lopitalo/features/sync/data/local_engine/key_agreement.dart';

import 'journal_store_test.dart' show signed;
import 'sync_test_stack.dart';

void main() {
  late SyncTestStack a;
  late SyncTestStack b;
  late String id;

  setUp(() async {
    a = await SyncTestStack.owner();
    b = await SyncTestStack.fresh();
    await b.join(a);
    id = a.t.context.value.establishmentId;
    await a.engine.start();
    await b.engine.start();
  });
  tearDown(() async {
    await a.dispose();
    await b.dispose();
  });

  Future<Uri> peer(SyncTestStack s) async =>
      (await s.transport.endpoints()).first;
  Future<List<int>> key(SyncTestStack s) async =>
      (await s.store.load(id)).extractBytes();
  Future<void> setting(SyncTestStack s, String value) async {
    final db = s.t.manager.db;
    final row = (await db.select(db.establishmentSettings).get()).first.id;
    await s.t.writer.update('establishment_settings', row, {
      'value_json': value,
    });
  }

  test('deux téléphones activés en ligne, sans clé, échangent', () async {
    await a.store.destroy(id);
    await b.store.destroy(id);
    await setting(a, '321');
    expect(await b.engine.exchange(await peer(a)), 1);
    expect(await key(a), await key(b));
  });

  test('des clés différentes convergent vers la même', () async {
    await b.store.save(id, base64Encode(List.filled(32, 255)));
    expect(await key(a), isNot(await key(b)));
    await setting(a, '654');
    expect(await b.engine.exchange(await peer(a)), 1);
    expect(await key(a), await key(b));
    // L'autre sens marche aussi, sans nouvel accord.
    await setting(b, '655');
    expect(await b.engine.exchange(await peer(a)), 0);
    expect(await a.engine.exchange(await peer(b)), 0);
    expect(await a.engine.journal.vector(), await b.engine.journal.vector());
  });

  test('un téléphone inconnu ou suspendu ne reçoit pas la clé', () async {
    await b.store.destroy(id);
    final device = b.t.context.value.deviceId;
    await a.t.manager.db.customStatement(
      'UPDATE devices SET revoked_at = ? WHERE id = ?',
      ['2026-01-01T00:00:00.000Z', device],
    );
    await expectLater(
      b.engine.exchange(await peer(a)),
      throwsA(isA<PeerUnknown>()),
    );
    await expectLater(b.store.load(id), throwsStateError);
    await a.t.manager.db.customStatement('DELETE FROM devices WHERE id = ?', [
      device,
    ]);
    await expectLater(
      b.engine.exchange(await peer(a)),
      throwsA(isA<PeerUnknown>()),
    );
    await expectLater(b.store.load(id), throwsStateError);
  });

  test('une demande d’accord rejouée ou expirée est refusée', () async {
    String? hello;
    await b.engine.agreement.agree((packet) {
      hello ??= packet;
      return a.engine.agreement.respond(packet, onChanged: () {});
    });
    final late = KeyAgreement(
      manager: a.t.manager,
      context: a.t.context,
      keys: a.t.keys,
      keyStore: a.store,
      now: () => DateTime.now().add(const Duration(minutes: 10)),
    );
    await expectLater(late.respond(hello!, onChanged: () {}), throwsStateError);
    // Rejouée à temps, elle rend une offre que seul le demandeur peut lire ;
    // une deuxième fois, elle est refusée.
    await a.engine.agreement.respond(hello!, onChanged: () {});
    await expectLater(
      a.engine.agreement.respond(hello!, onChanged: () {}),
      throwsStateError,
    );
  });

  test('une modification refusée ne bloque pas les autres', () async {
    final db = a.t.manager.db;
    final row = (await db.select(db.establishmentSettings).get()).last.id;
    final bad = await signed(a, id: 'mauvaise', row: 'ligne-absente');
    final good = await signed(a, id: 'bonne', row: row);
    final (count, refused) = await b.engine.journal.receiveEach([bad, good]);
    expect(count, 1);
    expect(refused, {a.t.context.value.deviceId});
  });

  test('un patient admis hors ligne arrive avec son admission', () async {
    // Infirmier limité à son service : son droit sur le patient ne se voit
    // qu'avec l'admission, écrite après le dossier.
    final db = a.t.manager.db;
    final unit = (await db.select(db.units).get()).first.id;
    final staff = await a.t.writer.insert('accounts', {
      'username': 'service-fictif',
      'last_name': 'Fictif',
      'first_name': 'Soin',
      'status': 'active',
    });
    final role = (await db.select(db.roles).get()).firstWhere(
      (r) => r.name == 'Médecin',
    );
    await a.t.writer.insert('account_roles', {
      'account_id': staff,
      'role_id': role.id,
    });
    await a.t.writer.insert('account_units', {
      'account_id': staff,
      'unit_id': unit,
    });
    await db.customStatement('UPDATE devices SET account_id = ? WHERE id = ?', [
      staff,
      b.t.context.value.deviceId,
    ]);
    await b.engine.exchange(await peer(a));
    await b.t.manager.db.customStatement(
      'UPDATE devices SET account_id = ? WHERE id = ?',
      [staff, b.t.context.value.deviceId],
    );
    b.t.context.value = b.t.context.value.withAccount(staff);
    b.current.value = await AccountDirectory(b.t.manager).loadAccount(staff);
    final patient = await b.patient();
    await b.t.writer.insert('admissions', {
      'patient_id': patient,
      'unit_id': unit,
      'admitted_at': DateTime.now().toUtc(),
    });
    await a.engine.exchange(await peer(b));
    final received = await db.select(db.patients).get();
    expect(received.map((p) => p.id), contains(patient));
  });

  test('un long journal part en plusieurs lots, sans trou', () async {
    final journal = a.engine.journal;
    final all = await journal.missing({});
    var vector = <String, String>{};
    final seen = <String>{};
    var batches = 0;
    while (true) {
      final batch = await journal.batch(vector, maxBytes: 20000);
      seen.addAll(batch.operations.map((o) => o.id));
      vector = {...vector, ...batch.vector};
      batches++;
      if (!batch.more) break;
    }
    expect(batches, greaterThan(2));
    expect(seen, all.map((o) => o.id).toSet());
  });

  test('deux téléphones identiques ne se renvoient rien', () async {
    await b.engine.exchange(await peer(a));
    final batch = await a.engine.journal.batch(
      const {},
      peerDigests: await b.engine.journal.digests(),
    );
    expect(batch.operations, isEmpty);
  });

  test('une ligne de la copie initiale accepte sa création', () async {
    final op = (await a.engine.journal.missing(
      {},
    )).firstWhere((o) => o.table == 'units' && o.action == 'insert');
    final db = b.t.manager.db;
    await db.customStatement('DELETE FROM ops WHERE id = ?', [op.id]);
    final store = JournalStore(db, id);
    await expectLater(store.receive([op]), throwsStateError);
    expect((await store.receiveEach([op])).$1, 1);
  });
}
