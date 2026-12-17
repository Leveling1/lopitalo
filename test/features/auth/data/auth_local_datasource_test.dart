import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/establishment_code.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/security/activation_codes.dart';
import 'package:lopitalo/core/security/device_lock.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_exceptions.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';

import '../../../core/database/test_database.dart';
import '../../establishment/data/establishment_local_datasource_test.dart'
    show fakeSetup;

class _FakeLock implements DeviceLock {
  DeviceLockResult next = DeviceLockResult.success;

  @override
  Future<DeviceLockResult> unlock(String reason) async => next;
}

void main() {
  late TestDatabase t;
  late AuthLocalDataSource auth;
  late _FakeLock lock;
  late CurrentAccountHolder current;
  late String ownerUsername;
  var clock = DateTime.utc(2027, 1, 14, 8);

  setUp(() async {
    clock = DateTime.utc(2027, 1, 14, 8);
    t = await TestDatabase.create();
    await t.manager.destroy();
    t.context.clear();
    current = CurrentAccountHolder();
    final sessions = LocalSessionStore(t.manager, t.context);
    final accounts = AccountDirectory(t.manager);
    const hasher = PasswordHasher(params: Argon2Params.fastForTests);
    lock = _FakeLock();
    final (result, _) = await EstablishmentLocalDataSource(
      manager: t.manager,
      keys: t.keys,
      writer: t.writer,
      sessions: sessions,
      accounts: accounts,
      current: current,
      hasher: hasher,
      platform: 'android',
      now: () => clock,
    ).register(fakeSetup());
    ownerUsername = result.ownerUsername;
    auth = AuthLocalDataSource(
      manager: t.manager,
      keys: t.keys,
      writer: t.writer,
      sessions: sessions,
      accounts: accounts,
      current: current,
      context: t.context,
      hasher: hasher,
      deviceLock: lock,
      now: () => clock,
    );
  });
  tearDown(() async => t.dispose());

  String establishmentCode() =>
      EstablishmentCode.of(t.context.value.establishmentId);

  test(
    'code de l’établissement : reconnu, refusé, ou téléphone vierge',
    () async {
      final code = establishmentCode();
      final found = await auth.checkEstablishment(
        ' ${code.toLowerCase().substring(0, 2)} ${code.substring(2)}',
      );
      expect(found.name, 'Hôpital de Test');
      expect(found.code, code);
      await expectLater(
        auth.checkEstablishment('ZZZZZ'),
        throwsA(isA<WrongEstablishmentException>()),
      );
      await auth.wipe();
      await expectLater(
        auth.checkEstablishment(code),
        throwsA(isA<StaffNotEnrolledException>()),
      );
      await expectLater(
        auth.signIn('TESTEUR ALICE', 'MotDePasse1', establishmentCode: code),
        throwsA(isA<StaffNotEnrolledException>()),
      );
    },
  );

  test('une session relue refuse un compte suspendu reçu du serveur', () async {
    await auth.currentSession();
    await t.manager.db.customUpdate(
      "UPDATE accounts SET status='disabled' WHERE id=?",
      variables: [Variable(t.context.value.accountId!)],
    );
    await expectLater(
      auth.currentSession(),
      throwsA(isA<AccountDisabledException>()),
    );
  });

  test('après l’inscription, la session est ouverte', () async {
    expect(await auth.readStartPoint(), StartPoint.home);
    final context = await auth.readAccessContext();
    expect(context.establishment?.name, 'Hôpital de Test');
    expect(context.lastIdentifier, ownerUsername);
  });

  test('connexion : mauvais mot de passe puis bon', () async {
    await auth.signOut();
    expect(await auth.readStartPoint(), StartPoint.signIn);
    await expectLater(
      auth.signIn(ownerUsername, 'Faux12345'),
      throwsA(
        isA<WrongCredentialsException>().having(
          (e) => e.remaining,
          'essais restants',
          4,
        ),
      ),
    );
    final session = await auth.signIn(
      ' ${ownerUsername.toUpperCase()} ',
      'MotDePasse1',
    );
    expect(session.fullName, 'Testeur Alice');
  });

  test(
    'déconnexion : conserve le préremplissage sans rouvrir la session',
    () async {
      await auth.signOut();
      await t.manager.close();
      t.context.clear();
      final access = await auth.readAccessContext();
      expect(access.lastIdentifier, ownerUsername);
      expect(access.establishment?.name, 'Hôpital de Test');
      expect(await auth.readStartPoint(), StartPoint.signIn);
      expect(current.valueOrNull, isNull);
    },
  );

  test(
    'ancien administrateur : connexion et préremplissage par e-mail',
    () async {
      final db = t.manager.db;
      final owner = await db.select(db.accounts).getSingle();
      await t.writer.update('accounts', owner.id, {
        'username': 'TEST-atesteur',
      });
      expect(
        (await auth.readAccessContext()).lastIdentifier,
        'alice@exemple.test',
      );
      await auth.signOut();
      final session = await auth.signIn(' ALICE@EXEMPLE.TEST ', 'MotDePasse1');
      expect(session.fullName, 'Testeur Alice');
    },
  );

  test('un e-mail du personnel ne remplace pas son identifiant', () async {
    await t.writer.insert('accounts', {
      'username': 'TEST-bnouveau',
      'last_name': 'Nouveau',
      'first_name': 'Bob',
      'email': 'bob@exemple.test',
      'status': 'pending',
    });
    await expectLater(
      auth.signIn('bob@exemple.test', 'MotDePasse1'),
      throwsA(isA<WrongCredentialsException>()),
    );
  });

  test('identifiant inconnu : même erreur, sans compter', () async {
    await expectLater(
      auth.signIn('XXX-personne', 'MotDePasse1'),
      throwsA(isA<WrongCredentialsException>()),
    );
  });

  test('5 erreurs de mot de passe effacent les données', () async {
    for (var i = 0; i < 4; i++) {
      await expectLater(
        auth.signIn(ownerUsername, 'Faux12345'),
        throwsA(isA<WrongCredentialsException>()),
      );
    }
    await expectLater(
      auth.signIn(ownerUsername, 'Faux12345'),
      throwsA(isA<DeviceWipedException>()),
    );
    expect(await t.manager.exists(), isFalse);
    expect(await t.keys.exists(), isFalse);
    expect(await auth.readStartPoint(), StartPoint.welcome);
  });

  test('verrou : le verrou du téléphone rouvre la session', () async {
    await auth.lock();
    expect(await auth.readStartPoint(), StartPoint.unlock);
    lock.next = DeviceLockResult.noScreenLock;
    await expectLater(auth.unlock(), throwsA(isA<NoScreenLockException>()));
    lock.next = DeviceLockResult.success;
    expect((await auth.unlock()).fullName, 'Testeur Alice');
  });

  test(
    'la session reste ouverte après un long passage en arrière-plan',
    () async {
      await auth.touch();
      clock = clock.add(const Duration(days: 90));
      expect(await auth.lockIfIdle(), isFalse);
      expect(await auth.readStartPoint(), StartPoint.home);
      expect((await auth.currentSession()).fullName, 'Testeur Alice');
    },
  );

  test('restaure le contexte si la base est déjà ouverte', () async {
    t.context.clear();
    current.clear();
    expect(await auth.readStartPoint(), StartPoint.home);
    expect((await auth.currentSession()).fullName, 'Testeur Alice');
  });

  test('redémarrage après 90 jours hors ligne : session restaurée', () async {
    await auth.signOut();
    await auth.signIn(ownerUsername, 'MotDePasse1');
    final sessions = LocalSessionStore(t.manager, t.context);
    final openedAt = (await sessions.read())!.unlockedUntil;
    expect(openedAt, isNotNull);
    await t.manager.close();
    t.context.clear();
    current.clear();
    clock = clock.add(const Duration(days: 90));
    expect(await auth.readStartPoint(), StartPoint.home);
    expect((await auth.currentSession()).fullName, 'Testeur Alice');
    expect(t.context.value.accountId, current.value.accountId);
    expect((await sessions.read())!.unlockedUntil, openedAt);
  });

  test(
    'session devenue incohérente : reprend le compte lié au téléphone',
    () async {
      final linkedAccount = t.context.value.accountId;
      final otherAccount = await t.writer.insert('accounts', {
        'username': 'TEST-autre',
        'last_name': 'Fictif',
        'first_name': 'Bob',
        'status': 'active',
      });
      final sessions = LocalSessionStore(t.manager, t.context);
      await sessions.setAccount(otherAccount, unlockedUntil: clock);
      await t.manager.close();
      t.context.clear();
      current.clear();

      expect(await auth.readStartPoint(), StartPoint.signIn);
      expect(current.valueOrNull, isNull);
      final access = await auth.readAccessContext();
      expect(access.lastIdentifier, ownerUsername);
      expect(access.lastIsOwner, isTrue);
      final restored = await auth.signIn(access.lastIdentifier, 'MotDePasse1');
      expect(restored.fullName, 'Testeur Alice');
      expect((await sessions.read())!.accountId, linkedAccount);
    },
  );

  test(
    'verrouillage manuel : déverrouillage possible après 90 jours',
    () async {
      await auth.lock();
      clock = clock.add(const Duration(days: 90));
      expect(await auth.readStartPoint(), StartPoint.unlock);
      expect((await auth.unlock()).fullName, 'Testeur Alice');
    },
  );

  test('déconnexion volontaire : reste déconnecté après redémarrage', () async {
    await auth.signOut();
    await t.manager.close();
    t.context.clear();
    current.clear();
    clock = clock.add(const Duration(days: 90));
    expect(await auth.readStartPoint(), StartPoint.signIn);
    await expectLater(auth.unlock(), throwsA(isA<PasswordRequiredException>()));
  });

  test('démarrage : un appareil révoqué ne restaure pas la session', () async {
    await t.writer.update('devices', t.context.value.deviceId, {
      'revoked_at': clock,
    });
    await expectLater(
      auth.readStartPoint(),
      throwsA(isA<DeviceRevokedException>()),
    );
  });

  test('activation avec le code seul, puis connexion', () async {
    final code = ActivationCodes.generate();
    final id = await t.writer.insert('accounts', {
      'username': 'TEST-bnouveau',
      'last_name': 'Nouveau',
      'first_name': 'Bob',
      'status': 'pending',
      'activation_code_hash': await ActivationCodes.hash(code),
      'activation_expires_at': clock.add(const Duration(days: 7)),
    });
    // Simule le téléphone de Bob, lié à son compte lors de l’enrôlement.
    await t.manager.db.customStatement(
      'UPDATE devices SET account_id=? WHERE id=?',
      [id, t.context.value.deviceId],
    );
    await auth.signOut();

    await expectLater(
      auth.signIn(
        'NOUVEAU BOB',
        'peu importe1',
        establishmentCode: establishmentCode(),
      ),
      throwsA(isA<AccountNotActivatedException>()),
    );
    await expectLater(
      auth.checkInvite('ZZZZZZ'),
      throwsA(isA<InvalidInviteException>()),
    );
    final invited = await auth.checkInvite(code.toLowerCase());
    expect(invited.identifier, 'NOUVEAU BOB');
    expect(invited.fullName, 'Nouveau Bob');

    await auth.activate(code, 'Nouveau123');
    await auth.signOut();
    final session = await auth.signIn(
      'NOUVEAU BOB',
      'Nouveau123',
      establishmentCode: establishmentCode(),
    );
    expect(session.initials, 'NB');
    // Code à usage unique.
    await expectLater(
      auth.checkInvite(code),
      throwsA(isA<InvalidInviteException>()),
    );
    expect(id, isNotEmpty);
  });

  test(
    'un autre compte ne peut pas se connecter sur le téléphone lié au propriétaire',
    () async {
      final hash = await const PasswordHasher(
        params: Argon2Params.fastForTests,
      ).hash('Nouveau123');
      await t.writer.insert('accounts', {
        'username': 'TEST-autre',
        'last_name': 'Fictif',
        'first_name': 'Bob',
        'status': 'active',
        'password_hash': hash,
      });
      final code = establishmentCode();
      await auth.signOut();
      await expectLater(
        auth.signIn('FICTIF BOB', 'Nouveau123', establishmentCode: code),
        throwsA(isA<DeviceOfOtherAccountException>()),
      );
    },
  );

  test('personnel en attente sur le téléphone du propriétaire : refus clair, '
      'connexion et code', () async {
    final code = ActivationCodes.generate();
    await t.writer.insert('accounts', {
      'username': 'TEST-dattente',
      'last_name': 'Attente',
      'first_name': 'Dan',
      'status': 'pending',
      'activation_code_hash': await ActivationCodes.hash(code),
      'activation_expires_at': clock.add(const Duration(days: 7)),
    });
    await auth.signOut();
    await expectLater(
      auth.signIn(
        'ATTENTE DAN',
        'peu importe1',
        establishmentCode: establishmentCode(),
      ),
      throwsA(isA<DeviceOfOtherAccountException>()),
    );
    await expectLater(
      auth.checkInvite(code),
      throwsA(isA<DeviceOfOtherAccountException>()),
    );
    await expectLater(
      auth.activate(code, 'Nouveau123'),
      throwsA(isA<DeviceOfOtherAccountException>()),
    );
    // Le propriétaire se reconnecte normalement.
    expect(
      (await auth.signIn(ownerUsername, 'MotDePasse1')).fullName,
      'Testeur Alice',
    );
  });

  test('code expiré', () async {
    final code = ActivationCodes.generate();
    await t.writer.insert('accounts', {
      'username': 'TEST-cvieux',
      'last_name': 'Vieux',
      'first_name': 'Carl',
      'status': 'pending',
      'activation_code_hash': await ActivationCodes.hash(code),
      'activation_expires_at': clock.subtract(const Duration(days: 1)),
    });
    await expectLater(
      auth.checkInvite(code),
      throwsA(isA<InviteExpiredException>()),
    );
  });

  test('trop de codes faux : attente', () async {
    for (var i = 0; i < AuthLocalDataSource.maxActivationAttempts; i++) {
      await expectLater(
        auth.checkInvite('AAAAAA'),
        throwsA(isA<InvalidInviteException>()),
      );
    }
    await expectLater(
      auth.checkInvite('AAAAAA'),
      throwsA(isA<TooManyAttemptsException>()),
    );
  });

  test('appareil retiré par l’établissement : tout est effacé', () async {
    await t.writer.update('devices', t.context.value.deviceId, {
      'revoked_at': clock,
    });
    await auth.signOut();
    await expectLater(
      auth.signIn(ownerUsername, 'MotDePasse1'),
      throwsA(isA<DeviceRevokedException>()),
    );
    expect(await t.manager.exists(), isFalse);
  });
}
