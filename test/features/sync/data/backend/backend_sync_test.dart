import '../local_engine/sync_test_stack.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';
import 'package:lopitalo/features/sync/data/backend/backend_sync_exception.dart';
import 'package:lopitalo/features/sync/data/backend/backend_sync_store.dart';
import 'package:lopitalo/features/sync/data/repositories/backend_sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/entities/backend_sync.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_backend.dart';
import '../../../../support/clinic_stack.dart';

class FakeBackend implements SyncBackend {
  FakeBackend({this.id = 'test'});
  @override
  final String id;
  @override
  bool configured = true;
  final requests = <BackendSyncRequest>[];
  Future<BackendSyncPage> Function(BackendSyncRequest)? respond;
  @override
  Future<BackendSyncPage> exchange(BackendSyncRequest request) async {
    requests.add(request);
    return respond?.call(request) ?? page(request);
  }

  BackendSyncPage page(
    BackendSyncRequest r, {
    List<SyncOperation> operations = const [],
    List<Map<String, Object?>> snapshots = const [],
    String cursor = '1',
    bool more = false,
  }) => BackendSyncPage(
    acknowledgedIds: r.operations.map((o) => o.id).toSet(),
    operations: operations,
    cursor: cursor,
    hasMore: more,
    serverTime: DateTime.now().toUtc(),
    snapshots: snapshots,
  );
}

void main() {
  late ClinicStack c;
  late FakeBackend backend;
  BackendSyncRepositoryImpl repository({FakeBackend? remote}) =>
      BackendSyncRepositoryImpl(
        manager: c.t.manager,
        context: c.t.context,
        backend: remote ?? backend,
        clinical: c.clinical,
        writer: c.t.writer,
      );
  BackendSyncStore store([String id = 'test']) =>
      BackendSyncStore(c.t.manager.db, c.t.context.value, id);
  Future<String> patient() => c.t.writer.insert('patients', {
    'provisional_number': 'P-FICTIF-1',
    'last_name': 'Dossier fictif',
    'first_name': 'Exemple',
  });
  setUp(() async {
    c = await ClinicStack.create();
    backend = FakeBackend();
  });
  tearDown(() async {
    await c.dispose();
  });

  test(
    'un envoi refusé conserve la file et récupère les pages autorisées',
    () async {
      final id = await patient();
      final before = (await store().pending()).map((op) => op.id).toList();
      backend.respond = (r) async {
        if (r.operations.isNotEmpty) {
          throw const BackendSyncException(
            'Envoi refusé',
            retryable: false,
            canPull: true,
          );
        }
        if (r.cursor == null) return backend.page(r, more: true);
        return backend.page(
          r,
          cursor: '2',
          snapshots: [
            {
              'table': 'patients',
              'row': {
                'id': id,
                'establishment_id': r.establishmentId,
                'file_number': '42',
                'updated_at': '000000000000001-0000-server',
              },
            },
          ],
        );
      };
      expect((await repository().synchronize()).isLeft(), true);
      // Dès le premier refus, une lecture seule vérifie l'accès.
      expect(backend.requests[1].operations, isEmpty);
      expect((await store().pending()).map((op) => op.id), before);
      expect(
        (await store().checkpoint())?.lastError,
        contains('Le serveur a refusé certaines modifications'),
      );
      expect((await store().checkpoint())?.cursor, '2');
      final db = c.t.manager.db;
      expect((await db.select(db.patients).getSingle()).fileNumber, '42');
    },
  );

  test('une seule modification refusée ne bloque pas les autres', () async {
    while ((await repository().synchronize()).fold(
      (_) => false,
      (r) => r.hasMore,
    )) {}
    final ids = [for (var i = 0; i < 9; i++) await patient()];
    final all = await store().pending();
    final bad = all.firstWhere((o) => o.rowId == ids[4]).id;
    backend.respond = (r) async {
      if (r.operations.any((o) => o.id == bad)) {
        throw const BackendSyncException(
          'Envoi refusé',
          retryable: false,
          canPull: true,
        );
      }
      return backend.page(r);
    };
    final repo = repository();
    final result = await repo.synchronize();
    expect(result.fold((f) => f, (_) => null), isA<PartialSyncFailure>());
    expect((await store().pending()).map((o) => o.id), [bad]);

    // Les saisies suivantes partent sans renvoyer aussitôt la refusée.
    await patient();
    backend.requests.clear();
    await repo.synchronize();
    expect((await store().pending()).map((o) => o.id), [bad]);
    expect(
      backend.requests.expand((r) => r.operations).map((o) => o.id),
      isNot(contains(bad)),
    );
  });

  test('un refus de lecture ne valide aucune écriture', () async {
    await patient();
    backend.respond = (_) async => throw const BackendSyncException(
      'Accès refusé',
      retryable: false,
      canPull: true,
    );
    expect((await repository().synchronize()).isLeft(), true);
    expect(backend.requests, hasLength(2));
    expect((await store().checkpoint())?.cursor, isNull);
    expect(await store().pending(), isNotEmpty);
  });

  test(
    'écriture locale immédiate et journal conservé pendant une coupure',
    () async {
      final id = await patient();
      backend.respond = (_) async =>
          throw const BackendSyncException('Hors ligne');
      final before = (await store().pending()).length;
      expect((await repository().synchronize()).isLeft(), true);
      expect((await store().pending()).length, before);
      expect(
        (await c.t.manager.db.select(c.t.manager.db.patients).getSingle()).id,
        id,
      );
      expect((await store().checkpoint())?.cursor, isNull);
      expect((await store().checkpoint())?.leaseOwner, isNull);
      expect((await store().checkpoint())?.lastError, 'Hors ligne');
    },
  );

  test(
    'acquittement durable, curseur restauré et changement de backend',
    () async {
      await patient();
      expect((await repository().synchronize()).isRight(), true);
      expect(await store().pending(), isEmpty);
      expect((await store().checkpoint())?.cursor, '1');
      await c.t.manager.close();
      await c.t.manager.open();
      expect((await repository().synchronize()).isRight(), true);
      expect(backend.requests.last.cursor, '1');
      final other = FakeBackend(id: 'autre');
      expect((await repository(remote: other).synchronize()).isRight(), true);
      expect(other.requests.first.operations, isNotEmpty);
    },
  );

  test(
    'une réponse perdue renvoie les mêmes identifiants sans perdre la file',
    () async {
      await patient();
      final initialCount =
          (await c.t.manager.db.select(c.t.manager.db.ops).get()).length;
      final accepted = <String>{};
      var lost = true;
      backend.respond = (r) async {
        accepted.addAll(r.operations.map((o) => o.id));
        if (lost) {
          lost = false;
          throw const BackendSyncException('Réponse perdue');
        }
        return backend.page(r);
      };
      expect((await repository().synchronize()).isLeft(), true);
      expect((await repository().synchronize()).isRight(), true);
      expect(
        backend.requests[0].operations.map((o) => o.id),
        backend.requests[1].operations.map((o) => o.id),
      );
      expect(accepted.length, initialCount);
      expect(await store().pending(), isEmpty);
    },
  );

  test(
    'un verrou SQL empêche deux moteurs de synchroniser simultanément',
    () async {
      final waiting = Completer<BackendSyncPage>();
      final entered = Completer<void>();
      backend.respond = (r) {
        entered.complete();
        return waiting.future;
      };
      final first = repository().synchronize();
      await entered.future;
      final second = await repository().synchronize();
      expect(second.fold((_) => false, (r) => r.skipped), true);
      expect(backend.requests, hasLength(1));
      waiting.complete(backend.page(backend.requests.single));
      await first;
      final now = DateTime.now().toUtc();
      expect(await store().acquire('crash', now), true);
      expect(
        await store().acquire('restart', now.add(const Duration(minutes: 3))),
        true,
      );
      await store().release('restart');
    },
  );

  test(
    'un acquittement inconnu annule aussi le curseur et les reçus',
    () async {
      await patient();
      backend.respond = (r) async => BackendSyncPage(
        acknowledgedIds: {'inconnu'},
        operations: const [],
        cursor: '2',
        hasMore: false,
        serverTime: DateTime.now(),
      );
      expect((await repository().synchronize()).isLeft(), true);
      expect((await store().checkpoint())?.cursor, isNull);
      expect(await store().pending(), isNotEmpty);
      expect(
        await c.t.manager.db.select(c.t.manager.db.backendSyncReceipts).get(),
        isEmpty,
      );
    },
  );

  test(
    'une page invalide annule atomiquement les acquittements et la fusion',
    () async {
      final id = await patient();
      final op = SyncOperation(
        id: LocalWriter.newId(),
        establishmentId: c.t.context.value.establishmentId,
        hlc: (await c.t.writer.clock()).next().toString(),
        deviceId: c.t.context.value.deviceId,
        accountId: c.t.context.value.accountId,
        table: 'patients',
        rowId: id,
        action: 'update',
        changes: const {'phone': 'Fictif'},
        schemaVersion: 3,
        signature: 'invalide',
      );
      backend.respond = (r) async => backend.page(r, operations: [op]);
      expect((await repository().synchronize()).isLeft(), true);
      expect((await store().checkpoint())?.cursor, isNull);
      expect(
        (await c.t.manager.db.select(c.t.manager.db.patients).getSingle())
            .phone,
        isNull,
      );
    },
  );

  test(
    'un numéro serveur est reçu malgré une saisie locale plus récente',
    () async {
      final id = await patient();
      final old = (await c.t.writer.clock()).last.toString();
      backend.respond = (r) async {
        await c.t.writer.update('patients', id, {'phone': 'Téléphone fictif'});
        // Une seule écriture pendant le premier échange.
        backend.respond = (r) async => backend.page(r, cursor: '2');
        return backend.page(
          r,
          snapshots: [
            {
              'table': 'patients',
              'row': {
                'id': id,
                'establishment_id': r.establishmentId,
                'updated_at': old,
                'file_number': '42',
                'file_number_assigned_at': DateTime.now()
                    .toUtc()
                    .toIso8601String(),
              },
            },
          ],
        );
      };
      expect((await repository().synchronize()).isRight(), true);
      final row = await c.t.manager.db
          .select(c.t.manager.db.patients)
          .getSingle();
      expect(row.phone, 'Téléphone fictif');
      expect(row.fileNumber, '42');
      expect(await store().pending(), isEmpty);
    },
  );

  test(
    'pagination et absence de configuration ne bloquent pas le métier',
    () async {
      var n = 0;
      backend.respond = (r) async =>
          backend.page(r, cursor: '${++n}', more: n < 3);
      expect((await repository().synchronize()).isRight(), true);
      expect(backend.requests, hasLength(3));
      backend.configured = false;
      expect(
        (await repository().synchronize()).fold((_) => false, (r) => r.skipped),
        true,
      );
      await patient();
      expect(await store().pending(), isNotEmpty);
    },
  );
  test(
    'reçoit une opération signée ancienne sans la renvoyer au serveur',
    () async {
      final id = await patient();
      final draft = SyncOperation(
        id: LocalWriter.newId(),
        establishmentId: c.t.context.value.establishmentId,
        hlc: (await c.t.writer.clock()).next().toString(),
        deviceId: c.t.context.value.deviceId,
        accountId: c.t.context.value.accountId,
        table: 'patients',
        rowId: id,
        action: 'update',
        changes: const {'phone': 'Reçu fictif'},
        schemaVersion: 2,
        signature: '',
      );
      final op = SyncOperation.fromJson({
        ...draft.toJson(),
        'signature': await c.t.keys.sign(draft.bytesToSign),
      });
      backend.respond = (r) async => backend.page(r, operations: [op]);
      final result = await repository().synchronize();
      expect(result.fold((_) => 0, (r) => r.received), 1);
      expect(
        (await c.t.manager.db.select(c.t.manager.db.patients).getSingle())
            .phone,
        'Reçu fictif',
      );
      expect(await store().pending(), isEmpty);
    },
  );

  test(
    'une activation serveur actualise le personnel après synchronisation',
    () async {
      final id = await c.t.writer.insert('accounts', {
        'username': 'FICTIF-activation',
        'last_name': 'Personnel fictif',
        'first_name': 'Exemple',
        'status': 'pending',
        'activation_code_hash': 'empreinte-locale-fictive',
      });
      final db = c.t.manager.db;
      final users = UsersLocalDataSource(
        manager: c.t.manager,
        writer: c.t.writer,
        sessions: c.sessions,
      );
      final current = await users.readStaff(id);
      expect(current.selected.isPending, true);
      final journalSize = (await db.select(db.ops).get()).length;
      backend.respond = (r) async => backend.page(
        r,
        snapshots: [
          {
            'table': 'accounts',
            'row': {
              'id': id,
              'establishment_id': c.t.context.value.establishmentId,
              'status': 'active',
              'activated_at': DateTime.now().toUtc().toIso8601String(),
              'activation_attempts': 0,
              'updated_at':
                  '${(DateTime.now().millisecondsSinceEpoch + 1000).toString().padLeft(15, '0')}-0000-server',
            },
          },
        ],
      );
      expect((await repository().synchronize()).isRight(), true);
      final updated = await users.readStaff(id);
      expect(updated.selected.isPending, false);
      expect(updated.selected.status, 'Actif');
      expect(updated.filters.last, 'À activer · 0');
      expect((await db.select(db.ops).get()).length, journalSize);
    },
  );

  test(
    'importe la copie initiale sans écraser une saisie locale ni créer d’opération',
    () async {
      final id = await patient();
      final db = c.t.manager.db;
      final baseline = Map<String, Object?>.from(
        (await db.customSelect('SELECT * FROM patients').getSingle()).data,
      );
      final newId = LocalWriter.newId();
      await c.t.writer.update('patients', id, {
        'first_name': 'Saisie locale fictive',
      });
      final journalSize = (await db.select(db.ops).get()).length;
      backend.respond = (r) async => backend.page(
        r,
        snapshots: [
          {'table': 'patients', 'row': baseline, 'baseline': true},
          {
            'table': 'patients',
            'row': {
              ...baseline,
              'id': newId,
              'provisional_number': 'P-FICTIF-2',
            },
            'baseline': true,
          },
        ],
      );
      expect((await repository().synchronize()).isRight(), true);
      final rows = await db.select(db.patients).get();
      expect(rows, hasLength(2));
      expect(
        rows.singleWhere((r) => r.id == id).firstName,
        'Saisie locale fictive',
      );
      expect((await db.select(db.ops).get()).length, journalSize);
    },
  );
  test(
    'le reçu d’enrôlement P2P accompagne la première page même après un long journal',
    () async {
      final owner = await SyncTestStack.owner();
      final joined = await SyncTestStack.fresh();
      try {
        await joined.join(owner);
        final repo = BackendSyncRepositoryImpl(
          manager: joined.t.manager,
          context: joined.t.context,
          backend: backend,
          clinical: joined.clinical,
          writer: joined.t.writer,
        );
        expect((await repo.synchronize()).isRight(), true);
        final first = backend.requests.first;
        expect(first.enrollment, isNotNull);
        expect(first.enrollment!.rowId, joined.t.context.value.deviceId);
        expect(
          first.operations.any((o) => o.id == first.enrollment!.id),
          false,
        );
      } finally {
        await joined.dispose();
        await owner.dispose();
      }
    },
  );
  test(
    'une réussite renouvelle la date de synchronisation sans effacer la connexion locale',
    () async {
      final db = c.t.manager.db;
      final before = await db.select(db.localCredentials).getSingle();
      expect((await repository().synchronize()).isRight(), true);
      final after = await db.select(db.localCredentials).getSingle();
      expect(after.lastSyncAt, isNotNull);
      expect(after.lastFullLoginAt, before.lastFullLoginAt);
      expect(after.passwordErrors, before.passwordErrors);
    },
  );
}
