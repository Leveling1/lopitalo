import 'dart:convert';
import 'journal_store_test.dart' show signed;
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/sync/data/local_engine/operation_verifier.dart';
import 'package:lopitalo/features/sync/data/local_engine/peer_channel.dart';
import 'package:lopitalo/features/sync/data/transport/peer_transport_stub.dart';
import 'sync_test_stack.dart';

void main() {
  late SyncTestStack a;
  late SyncTestStack b;
  setUp(() async {
    a = await SyncTestStack.owner();
    b = await SyncTestStack.fresh();
  });
  tearDown(() async {
    await a.dispose();
    await b.dispose();
  });
  test(
    'enrôlement copie les données et la clé, conserve la clé privée propre et consomme le jeton',
    () async {
      final offer = await a.offer();
      final keyBefore = await b.t.keys.publicKey();
      await b.engine.importQr(offer);
      expect(
        b.t.context.value.establishmentId,
        a.t.context.value.establishmentId,
      );
      expect(b.t.context.value.deviceId, isNot(a.t.context.value.deviceId));
      expect(await b.t.keys.publicKey(), keyBefore);
      expect(
        await (await b.store.load(
          b.t.context.value.establishmentId,
        )).extractBytes(),
        await (await a.store.load(
          a.t.context.value.establishmentId,
        )).extractBytes(),
      );
      expect(
        (await b.t.manager.db.select(b.t.manager.db.establishments).get())
            .length,
        1,
      );
      expect(await b.engine.journal.vector(), await a.engine.journal.vector());
      // Un autre téléphone ne peut pas réutiliser le même QR.
      b.t.context.clear();
      await expectLater(b.enrollment.join(offer), throwsStateError);
    },
  );
  test('QR falsifié ou expiré ne rattache pas le téléphone', () async {
    final offer = jsonDecode(await a.offer()) as Map;
    offer['expires'] = 0;
    await expectLater(b.enrollment.join(jsonEncode(offer)), throwsStateError);
    expect(b.t.context.hasValue, false);
    final forged = jsonDecode(await a.offer()) as Map;
    forged['token'] = base64UrlEncode(List.filled(32, 1));
    await expectLater(b.enrollment.join(jsonEncode(forged)), throwsA(anything));
    expect(b.t.context.hasValue, false);
  });
  test(
    'échange bidirectionnel et simultané sans blocage, vecteurs puis aucune opération manquante',
    () async {
      await b.engine.importQr(await a.offer());
      // Le nouveau téléphone ouvre une session locale fictive du propriétaire.
      b.t.context.value = b.t.context.value.withAccount(
        a.t.context.value.accountId,
      );
      final row =
          (await a.t.manager.db
                  .select(a.t.manager.db.establishmentSettings)
                  .get())
              .first
              .id;
      final row2 =
          (await a.t.manager.db
                  .select(a.t.manager.db.establishmentSettings)
                  .get())[1]
              .id;
      await a.t.writer.update('establishment_settings', row, {
        'value_json': '123',
      });
      await b.t.writer.update('establishment_settings', row2, {
        'value_json': '456',
      });
      await Future.wait([
        a.engine.exchange((await b.transport.endpoints()).first),
        b.engine.exchange((await a.transport.endpoints()).first),
      ]).timeout(const Duration(seconds: 10));
      expect(
        await a.engine.journal.missing(await b.engine.journal.vector()),
        isEmpty,
      );
      expect(
        await b.engine.journal.missing(await a.engine.journal.vector()),
        isEmpty,
      );
      expect(await a.engine.exchange((await b.transport.endpoints()).first), 0);
    },
  );
  test(
    'QR chiffrés hors ordre : fusion sans avancer le vecteur de réception',
    () async {
      await b.engine.importQr(await a.offer());
      final row =
          (await a.t.manager.db
                  .select(a.t.manager.db.establishmentSettings)
                  .get())
              .first
              .id;
      final before = await b.engine.journal.vector();
      await a.t.writer.update('establishment_settings', row, {
        'value_json': '789',
      });
      final qr = await a.engine.exportQr();
      int? received;
      for (final part in qr.reversed) {
        received = await b.engine.importQr(part);
      }
      expect(received, 1);
      expect(await b.engine.journal.vector(), before);
      final rows = await b.t.manager.db
          .select(b.t.manager.db.establishmentSettings)
          .get();
      expect(rows.singleWhere((r) => r.id == row).valueJson, '789');
    },
  );
  test('canal refuse rejeu et mauvais lien de réponse', () async {
    await b.engine.importQr(await a.offer());
    Future<PeerChannel> channel(SyncTestStack s) async => PeerChannel(
      establishmentId: s.t.context.value.establishmentId,
      deviceId: s.t.context.value.deviceId,
      keys: s.t.keys,
      key: await s.store.load(s.t.context.value.establishmentId),
      verifier: OperationVerifier(
        s.t.manager.db,
        s.t.context.value.establishmentId,
      ),
    );
    final sender = await channel(a);
    final receiver = await channel(b);
    final packet = await sender.pack('request', {'vector': {}});
    await receiver.unpack(packet, 'request');
    await expectLater(receiver.unpack(packet, 'request'), throwsStateError);
    final reply = await sender.pack('response', {}, replyTo: 'real');
    await expectLater(
      receiver.unpack(reply, 'response', replyTo: 'wrong'),
      throwsStateError,
    );
  });
  test(
    'le téléphone est lié au compte choisi et ne peut pas signer comme le propriétaire',
    () async {
      final staff = await a.t.writer.insert('accounts', {
        'username': 'TEST-fictif',
        'last_name': 'Fictif',
        'first_name': 'Bob',
        'status': 'pending',
      });
      await a.engine.start();
      final offer = await a.engine.createEnrollment(
        (await a.transport.endpoints()).first,
        accountId: staff,
      );
      await b.engine.importQr(offer);
      final own = await OperationVerifier(
        a.t.manager.db,
        a.t.context.value.establishmentId,
      ).device(b.t.context.value.deviceId);
      expect(own.accountId, staff);
      final row =
          (await a.t.manager.db
                  .select(a.t.manager.db.establishmentSettings)
                  .get())
              .first
              .id;
      final forged = await signed(
        b,
        account: a.t.context.value.accountId,
        row: row,
      );
      await expectLater(a.engine.journal.receive([forged]), throwsStateError);
      // Le compte lié peut activer son propre mot de passe, sans users.manage.
      b.t.context.value = b.t.context.value.withAccount(staff);
      await b.t.writer.update('accounts', staff, {
        'status': 'active',
        'password_hash': 'empreinte-fictive',
        'activated_at': DateTime.now().toUtc(),
        'activation_code_hash': null,
        'activation_expires_at': null,
        'activation_attempts': 0,
      });
      final fresh = await b.engine.journal.missing(
        await a.engine.journal.vector(),
      );
      expect(await a.engine.journal.receive(fresh), 1);
      final invalid = await signed(b, id: 'no-permission', row: row);
      await expectLater(a.engine.journal.receive([invalid]), throwsStateError);
    },
  );
  test('recevoir sa révocation efface la base et les deux clés', () async {
    await b.engine.importQr(await a.offer());
    final id = b.t.context.value.establishmentId;
    await a.t.writer.update('devices', b.t.context.value.deviceId, {
      'revoked_at': DateTime.now().toUtc(),
    });
    await expectLater(
      b.engine.exchange((await a.transport.endpoints()).first),
      throwsStateError,
    );
    expect(b.t.context.hasValue, false);
    expect(await b.t.manager.exists(), false);
    expect(await b.t.keys.exists(), false);
    await expectLater(b.store.load(id), throwsStateError);
    expect(await a.t.keys.exists(), true);
  });
  test('web : arrêt et démarrage inoffensifs, aucun service natif', () async {
    final transport = UnsupportedPeerTransport();
    expect(transport.supported, false);
    expect(await transport.start('device', (_, _) async => ''), 0);
    expect(await transport.endpoints(), isEmpty);
    await transport.stop();
    await expectLater(
      transport.send(Uri.parse('http://localhost'), 'exchange', ''),
      throwsUnsupportedError,
    );
  });
}
