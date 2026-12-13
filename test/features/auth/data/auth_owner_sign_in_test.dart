import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/security/device_lock.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_exceptions.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/auth_remote_datasource.dart';
import 'package:lopitalo/features/auth/data/models/owner_bootstrap.dart';
import 'package:lopitalo/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import '../../../core/database/test_database.dart';
import 'owner_bootstrap_fixture.dart';
import 'owner_clinical_bootstrap_fixture.dart';

class _Remote implements AuthRemoteDataSource {
  int calls = 0;
  Exception? error;
  Map<String, dynamic> json = fakeOwnerBootstrapJson();
  @override
  Future<OwnerBootstrap> signInOwner(String email, String password) async {
    calls++;
    expect(email.trim().toLowerCase(), fakeOwnerEmail);
    if (error != null) throw error!;
    return OwnerBootstrap.fromJson(json);
  }
}

class _Lock implements DeviceLock {
  @override
  Future<DeviceLockResult> unlock(String reason) async =>
      DeviceLockResult.success;
}

void main() {
  late TestDatabase t;
  late AuthLocalDataSource local;
  late AuthRepositoryImpl repo;
  late _Remote remote;
  late CurrentAccountHolder current;

  setUp(() async {
    t = await TestDatabase.create();
    await t.manager.destroy();
    await t.keys.destroy();
    t.context.clear();
    current = CurrentAccountHolder();
    local = AuthLocalDataSource(
      manager: t.manager,
      keys: t.keys,
      writer: t.writer,
      sessions: LocalSessionStore(t.manager, t.context),
      accounts: AccountDirectory(t.manager),
      current: current,
      context: t.context,
      hasher: const PasswordHasher(params: Argon2Params.fastForTests),
      deviceLock: _Lock(),
    );
    remote = _Remote();
    repo = AuthRepositoryImpl(local, remote, platform: 'android');
  });
  tearDown(() async => t.dispose());

  test(
    'premier e-mail : restaure les UUID, ouvre la direction, puis reste hors ligne',
    () async {
      final result = await repo.signIn(
        ' OWNER@EXAMPLE.INVALID ',
        'Fictif12345',
      );
      expect(result.isRight(), isTrue, reason: result.toString());
      expect(
        result.getOrElse(() => throw StateError('échec')).workspace,
        WorkspaceKind.direction,
      );
      expect(t.context.value.establishmentId, fakeEstablishmentId);
      expect(t.context.value.accountId, fakeOwnerId);
      expect(current.value.can(Permissions.usersManage), isTrue);
      final db = t.manager.db;
      final account = await db.select(db.accounts).getSingle();
      expect(account.username, fakeOwnerEmail);
      expect(account.passwordHash, startsWith(r'$argon2id$'));
      final unit = await db.select(db.units).getSingle();
      expect(unit.id, '00000000-0000-0000-0000-000000000004');
      expect(unit.createdAt, DateTime.utc(2026, 12, 1));
      expect(
        (await db.select(db.establishmentSettings).getSingle()).valueJson,
        '{"name":"Établissement fictif"}',
      );
      expect(await local.readStartPoint(), StartPoint.home);
      await local.signOut();
      remote.error = ConnectionExeption(message: 'Hors ligne');
      final offline = await repo.signIn(fakeOwnerEmail, 'Fictif12345');
      expect(offline.isRight(), isTrue);
      expect(remote.calls, 1);
    },
  );

  test('redémarrage : reconnexion locale sans accès au serveur', () async {
    expect(
      (await repo.signIn(fakeOwnerEmail, 'Fictif12345')).isRight(),
      isTrue,
    );
    await t.manager.close();
    t.context.clear();
    current.clear();
    remote.error = ConnectionExeption(message: 'Hors ligne');
    final result = await repo.signIn(fakeOwnerEmail, 'Fictif12345');
    expect(result.isRight(), isTrue);
    expect(remote.calls, 1);
    expect(t.context.value.establishmentId, fakeEstablishmentId);
  });

  test(
    'première connexion : dossiers complets hors ligne, secrets du personnel exclus',
    () async {
      remote.json = fakeClinicalBootstrapJson();
      final result = await repo.signIn(fakeOwnerEmail, 'Fictif12345');
      expect(result.isRight(), isTrue, reason: result.toString());
      final db = t.manager.db;
      final patient = await db.select(db.patients).getSingle();
      expect(patient.id, 'patient-fictif');
      expect(patient.firstName, '');
      final admission = await db.select(db.admissions).getSingle();
      expect(admission.dischargedAt, isNull);
      expect(admission.plannedDischargeAt, DateTime.utc(2026, 12, 12, 23));
      expect(
        (await db.select(db.diagnoses).getSingle()).certainty,
        'suspected',
      );
      expect(
        (await db.select(db.clinicalNotes).getSingle()).content,
        'Observation entièrement fictive',
      );
      final staff = (await db.select(db.accounts).get()).singleWhere(
        (a) => !a.isOwner,
      );
      expect(staff.passwordHash, isNull);
      expect(staff.activationCodeHash, isNull);
      await local.signOut();
      remote.error = ConnectionExeption(message: 'Hors ligne');
      expect(
        (await repo.signIn(fakeOwnerEmail, 'Fictif12345')).isRight(),
        isTrue,
      );
      expect(remote.calls, 1);
      expect(await db.select(db.patients).get(), hasLength(1));
    },
  );

  test(
    'dossier clinique d’un autre établissement : amorçage entièrement annulé',
    () async {
      remote.json = fakeClinicalBootstrapJson();
      ((remote.json['tables'] as Map)['clinical_notes'] as List)
              .single['establishment_id'] =
          'autre';
      expect(
        (await repo.signIn(fakeOwnerEmail, 'Fictif12345')).isLeft(),
        isTrue,
      );
      expect(await t.manager.db.select(t.manager.db.patients).get(), isEmpty);
      expect(await t.manager.db.select(t.manager.db.accounts).get(), isEmpty);
    },
  );

  test(
    'hors ligne au premier accès : message clair, aucune installation',
    () async {
      remote.error = ConnectionExeption(
        message: 'Internet nécessaire au premier accès.',
      );
      final result = await repo.signIn(fakeOwnerEmail, 'Fictif12345');
      expect(
        result.swap().getOrElse(() => throw StateError('échec')),
        isA<ConnectionFailure>(),
      );
      expect(await t.manager.exists(), isFalse);
      expect(t.context.hasValue, isFalse);
    },
  );

  test('identifiant du personnel non rattaché : aucun appel distant', () async {
    expect((await repo.signIn('TEST-atest', 'Fictif12345')).isLeft(), isTrue);
    expect(remote.calls, 0);
  });

  test('mauvais mot de passe local : aucun repli en ligne', () async {
    await repo.signIn(fakeOwnerEmail, 'Fictif12345');
    final result = await repo.signIn(fakeOwnerEmail, 'Faux12345');
    expect(
      result.swap().getOrElse(() => throw StateError('échec')),
      isA<CredentialsFailure>(),
    );
    expect(remote.calls, 1);
  });

  test('un autre établissement ne remplace pas la base locale', () async {
    await repo.signIn(fakeOwnerEmail, 'Fictif12345');
    expect(
      (await repo.signIn('other@example.invalid', 'Fictif12345')).isLeft(),
      isTrue,
    );
    expect(remote.calls, 1);
    expect(t.context.value.establishmentId, fakeEstablishmentId);
  });

  test('un refus propriétaire distant ne crée rien', () async {
    remote.error = const OwnerAccessException();
    final result = await repo.signIn(fakeOwnerEmail, 'Fictif12345');
    expect(
      result.swap().getOrElse(() => throw StateError('échec')),
      isA<PermissionFailure>(),
    );
    expect(await t.manager.exists(), isFalse);
  });

  test(
    'copie incohérente : transaction annulée et nouvelle tentative possible',
    () async {
      final tables = remote.json['tables'] as Map;
      (tables['units'] as List).first['establishment_id'] = 'autre';
      expect(
        (await repo.signIn(fakeOwnerEmail, 'Fictif12345')).isLeft(),
        isTrue,
      );
      expect(t.context.hasValue, isFalse);
      expect(await LocalSessionStore(t.manager, t.context).read(), isNull);
      expect(await t.manager.db.select(t.manager.db.accounts).get(), isEmpty);
      remote.json = fakeOwnerBootstrapJson();
      expect(
        (await repo.signIn(fakeOwnerEmail, 'Fictif12345')).isRight(),
        isTrue,
      );
    },
  );
}
