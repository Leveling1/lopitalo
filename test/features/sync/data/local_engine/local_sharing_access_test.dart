import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/features/sync/data/local_engine/transit_cipher.dart';
import 'package:lopitalo/features/sync/data/repositories/local_sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/repositories/local_sync_repository.dart';

import 'sync_test_stack.dart';

void main() {
  late SyncTestStack a;
  late SyncTestStack b;
  late String staff;

  setUp(() async {
    a = await SyncTestStack.owner();
    b = await SyncTestStack.fresh();
    staff = await a.t.writer.insert('accounts', {
      'username': 'relais-fictif',
      'last_name': 'Fictif',
      'first_name': 'Relais',
      'status': 'active',
    });
  });

  tearDown(() async {
    await a.dispose();
    await b.dispose();
  });

  Future<void> enrollStaff() async {
    await a.engine.start();
    await b.engine.importQr(
      await a.engine.createEnrollment(
        (await a.transport.endpoints()).first,
        accountId: staff,
      ),
    );
    b.t.context.value = b.t.context.value.withAccount(staff);
    b.current.value = await AccountDirectory(b.t.manager).loadAccount(staff);
    expect(b.current.value.permissions, isEmpty);
    expect(b.current.value.isOwner, isFalse);
  }

  test('un compte sans permissions initialise le premier appareil', () async {
    final device = a.t.context.value.deviceId;
    await a.t.manager.db.customStatement(
      'UPDATE devices SET account_id = ? WHERE id = ?',
      [staff, device],
    );
    a.t.context.value = a.t.context.value.withAccount(staff);
    a.current.value = await AccountDirectory(a.t.manager).loadAccount(staff);
    expect(a.current.value.permissions, isEmpty);
    expect(a.current.value.isOwner, isFalse);

    expect(await a.engine.exportQr(), isNotEmpty);
    expect(
      await (await a.store.load(
        a.t.context.value.establishmentId,
      )).extractBytes(),
      hasLength(32),
    );
    await expectLater(a.offer(), throwsStateError);
  });

  test('un compte sans permissions reçoit et relaie par QR et Wi-Fi', () async {
    await enrollStaff();
    final row =
        (await a.t.manager.db
                .select(a.t.manager.db.establishmentSettings)
                .get())
            .first
            .id;
    await a.t.writer.update('establishment_settings', row, {
      'value_json': '789',
    });

    int? received;
    for (final code in await a.engine.exportQr()) {
      received = await b.engine.importQr(code);
    }
    expect(received, 1);
    for (final code in await b.engine.exportQr()) {
      received = await a.engine.importQr(code);
    }
    expect(received, 0);
    expect(await b.engine.exchange((await a.transport.endpoints()).first), 0);
    await expectLater(b.offer(), throwsStateError);
    await expectLater(b.enrollment.accounts(), throwsStateError);
  });

  test(
    'une clé absente avec plusieurs appareils produit une erreur précise',
    () async {
      await enrollStaff();
      final id = b.t.context.value.establishmentId;
      await b.store.destroy(id);
      final result = await LocalSyncRepositoryImpl(
        b.engine,
      ).execute(LocalSyncAction.exportQr);
      result.fold((failure) {
        expect(failure.message, contains('clé de partage local manque'));
        expect(failure.message, contains('enrôlement'));
        expect(failure.message, isNot(contains('droits')));
      }, (_) => fail('Le partage ne doit pas créer une clé différente.'));
      await expectLater(b.store.load(id), throwsStateError);
      await expectLater(
        b.enrollment.ensureKey(),
        throwsA(isA<LocalSharingKeyMissing>()),
      );
    },
  );

  test(
    'un appareil révoqué ne peut pas initialiser la clé ni exporter',
    () async {
      await a.t.writer.update('devices', a.t.context.value.deviceId, {
        'revoked_at': DateTime.now().toUtc(),
      });
      await expectLater(a.enrollment.ensureKey(), throwsStateError);
      await expectLater(a.engine.exportQr(), throwsStateError);
      await expectLater(
        a.store.load(a.t.context.value.establishmentId),
        throwsStateError,
      );
    },
  );
}
