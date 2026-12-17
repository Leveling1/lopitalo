import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_exceptions.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';

import '../staff_test_stack.dart';

void main() {
  late StaffTestStack s;

  setUp(() async => s = await StaffTestStack.create());
  tearDown(() async => s.dispose());

  Future<IssuedCode> createNurse() async {
    final data = await s.users.readStaff(null);
    final nurse = data.roles.indexOf('Infirmier');
    return s.users.createAccount(
      NewStaff(
        lastName: 'Nouveau',
        middleName: 'Fictif',
        firstName: 'Bob',
        phone: '+243000000000',
        roleId: data.roleIds[nurse],
        unitIds: {data.serviceIds.first},
      ),
    );
  }

  test('liste le propriétaire, les rôles et les services', () async {
    final data = await s.users.readStaff(null);
    expect(data.staff.single.name, 'Testeur Alice');
    expect(data.staff.single.status, 'Actif');
    expect(data.roles, contains('Infirmier'));
    expect(data.services, isNotEmpty);
  });

  /// Simule la copie installée sur le téléphone enrôlé pour ce compte.
  Future<void> bind(String accountId) => s.t.manager.db.customStatement(
    'UPDATE devices SET account_id=? WHERE id=?',
    [accountId, s.t.context.value.deviceId],
  );

  test("crée un compte à activer, puis la personne l'active", () async {
    final issued = await createNurse();
    expect(issued.code, hasLength(6));
    expect(issued.validity, 'Valable 7 jours');
    expect(issued.name, 'Nouveau Fictif Bob');
    expect(issued.loginIdentifier, 'NOUVEAU FICTIF BOB');
    expect(issued.establishmentCode, hasLength(5));
    expect(issued.shareMessage, contains('NOUVEAU FICTIF BOB'));
    expect(issued.shareMessage, contains(issued.establishmentCode));
    expect(issued.shareMessage, isNot(contains('+243000000000')));

    final data = await s.users.readStaff(issued.accountId);
    expect(data.selected.isPending, isTrue);
    expect(data.selected.name, 'Nouveau Fictif Bob');
    expect(data.selected.line, contains('Infirmier'));
    expect(data.pendingTitle, 'Compte à activer');
    expect(
      data.pendingFacts,
      contains(("Code de l'établissement", issued.establishmentCode, true)),
    );

    // Le code n'est jamais enregistré en clair.
    final db = s.t.manager.db;
    final ops = await db.select(db.ops).get();
    expect(ops.any((o) => o.changesJson.contains(issued.code)), isFalse);

    await bind(issued.accountId);
    await s.auth.signOut();
    final invited = await s.auth.checkInvite(issued.code);
    expect(invited.fullName, 'Nouveau Fictif Bob');
    expect(invited.identifier, 'NOUVEAU FICTIF BOB');
    final session = await s.auth.activate(issued.code, 'Nouveau123');
    expect(session.roleLabel, 'Infirmier');
    final access = await s.auth.readAccessContext();
    expect(access.lastIdentifier, 'NOUVEAU FICTIF BOB');
    expect(access.lastIsOwner, isFalse);
    expect(access.establishment?.code, issued.establishmentCode);

    // Majuscules, accents, tirets et espaces ne comptent pas ; le postnom
    // oublié est accepté.
    for (final typed in [
      'NOUVEAU FICTIF BOB',
      '  nouveau   fictif bob ',
      'Nouveau-Fictif Bob',
      'nouveau bob',
    ]) {
      await s.auth.signOut();
      final signedIn = await s.auth.signIn(
        typed,
        'Nouveau123',
        establishmentCode: issued.establishmentCode.toLowerCase(),
      );
      expect(signedIn.initials, 'NB', reason: typed);
    }
  });

  test(
    'personnel : ni téléphone, ni e-mail, ni ancien nom d’utilisateur',
    () async {
      final issued = await createNurse();
      await bind(issued.accountId);
      await s.auth.activate(issued.code, 'Nouveau123');
      await s.auth.signOut();
      final db = s.t.manager.db;
      final row = await (db.select(
        db.accounts,
      )..where((a) => a.id.equals(issued.accountId))).getSingle();
      for (final typed in ['+243000000000', row.username, 'fictif bob', '']) {
        await expectLater(
          s.auth.signIn(
            typed,
            'Nouveau123',
            establishmentCode: issued.establishmentCode,
          ),
          throwsA(isA<WrongCredentialsException>()),
          reason: typed,
        );
      }
      // Sans code, seul le créateur de l'établissement est cherché.
      await expectLater(
        s.auth.signIn('NOUVEAU FICTIF BOB', 'Nouveau123'),
        throwsA(isA<WrongCredentialsException>()),
      );
    },
  );

  test('personnel : code d’un autre établissement, mauvais mot de passe, '
      'compte suspendu', () async {
    final issued = await createNurse();
    await bind(issued.accountId);
    await s.auth.activate(issued.code, 'Nouveau123');
    await s.auth.signOut();
    Future<void> signIn(String password, String code) =>
        s.auth.signIn('NOUVEAU FICTIF BOB', password, establishmentCode: code);
    await expectLater(
      signIn('Nouveau123', 'ZZZZZ'),
      throwsA(isA<WrongEstablishmentException>()),
    );
    await expectLater(
      signIn('Mauvais123', issued.establishmentCode),
      throwsA(
        isA<WrongCredentialsException>().having((e) => e.remaining, 'reste', 4),
      ),
    );
    await s.t.manager.db.customStatement(
      "UPDATE accounts SET status='disabled' WHERE id=?",
      [issued.accountId],
    );
    await expectLater(
      signIn('Nouveau123', issued.establishmentCode),
      throwsA(isA<AccountDisabledException>()),
    );
  });

  test('homonymes : le téléphone ouvre le compte qui lui est lié', () async {
    await createNurse();
    final second = await createNurse();
    await bind(second.accountId);
    await s.auth.activate(second.code, 'Nouveau123');
    await s.auth.signOut();
    await s.auth.signIn(
      'NOUVEAU FICTIF BOB',
      'Nouveau123',
      establishmentCode: second.establishmentCode,
    );
    expect(s.current.value.accountId, second.accountId);
  });

  test('personnel : respecte le compte lié à l’appareil', () async {
    final issued = await createNurse();
    await expectLater(
      s.auth.signIn(
        'NOUVEAU FICTIF BOB',
        'Nouveau123',
        establishmentCode: issued.establishmentCode,
      ),
      throwsA(isA<DeviceOfOtherAccountException>()),
    );
  });

  test('un nouveau code ne ferme pas la session déjà ouverte', () async {
    final first = await createNurse();
    await bind(first.accountId);
    await s.auth.signOut();
    await s.auth.activate(first.code, 'Nouveau123');
    final again = await s.users.issueCode(first.accountId);
    // Retour dans l'application, puis redémarrage.
    expect((await s.auth.currentSession()).initials, 'NB');
    expect(await s.auth.readStartPoint(), StartPoint.home);
    // Après une déconnexion volontaire, l'ancien mot de passe est refusé.
    await s.auth.signOut();
    await expectLater(
      s.auth.signIn(
        'NOUVEAU FICTIF BOB',
        'Nouveau123',
        establishmentCode: first.establishmentCode,
      ),
      throwsA(isA<AccountNotActivatedException>()),
    );
    await s.auth.activate(again.code, 'Autre12345');
    expect(await s.auth.readStartPoint(), StartPoint.home);
  });

  test('homonyme : identifiant suivant', () async {
    final first = await createNurse();
    final second = await createNurse();
    final db = s.t.manager.db;
    Future<String> username(String id) async => (await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(id))).getSingle()).username;
    expect(await username(first.accountId), endsWith('-bnouveau'));
    expect(
      await username(second.accountId),
      '${await username(first.accountId)}2',
    );
  });

  test("nouveau code : l'ancien ne marche plus", () async {
    final first = await createNurse();
    final second = await s.users.issueCode(first.accountId);
    // Simule le téléphone enrôlé pour Bob : un téléphone, un compte.
    await s.t.manager.db.customStatement(
      'UPDATE devices SET account_id=? WHERE id=?',
      [first.accountId, s.t.context.value.deviceId],
    );
    await expectLater(
      s.auth.checkInvite(first.code),
      throwsA(isA<InvalidInviteException>()),
    );
    expect(
      (await s.auth.checkInvite(second.code)).fullName,
      'Nouveau Fictif Bob',
    );
    expect(second.loginIdentifier, 'NOUVEAU FICTIF BOB');
  });

  test('suspendre puis réactiver', () async {
    final issued = await createNurse();
    await s.users.setSuspended(issued.accountId, true);
    var data = await s.users.readStaff(issued.accountId);
    expect(data.selected.isDisabled, isTrue);
    expect(data.desktopFilters.last, 'Suspendus · 1');
    await expectLater(
      s.auth.checkInvite(issued.code),
      throwsA(isA<InvalidInviteException>()),
    );
    await s.users.setSuspended(issued.accountId, false);
    data = await s.users.readStaff(issued.accountId);
    expect(data.selected.isPending, isTrue);
  });

  test('réactiver un compte déjà activé lui rend son accès', () async {
    final issued = await createNurse();
    // Activation reçue du serveur : sans l'empreinte du mot de passe.
    await s.t.manager.db.customStatement(
      "UPDATE accounts SET status='active', activated_at=?, "
      'password_hash=NULL WHERE id=?',
      ['2026-12-17T02:00:00.000Z', issued.accountId],
    );
    await s.users.setSuspended(issued.accountId, true);
    await s.users.setSuspended(issued.accountId, false);
    var member = (await s.users.readStaff(issued.accountId)).selected;
    expect(member.isPending, isFalse);
    expect(member.isDisabled, isFalse);

    // Mot de passe réinitialisé, pas encore choisi : il reste à activer.
    await s.users.issueCode(issued.accountId);
    await s.users.setSuspended(issued.accountId, true);
    await s.users.setSuspended(issued.accountId, false);
    member = (await s.users.readStaff(issued.accountId)).selected;
    expect(member.isPending, isTrue);
  });

  test('le propriétaire ne peut pas être suspendu', () async {
    await expectLater(
      s.users.setSuspended(s.ownerId, true),
      throwsA(isA<StaffActionException>()),
    );
  });

  test('change le rôle et les services, sans doublon de lien', () async {
    final issued = await createNurse();
    final data = await s.users.readStaff(issued.accountId);
    final doctor = data.roleIds[data.roles.indexOf('Médecin')];
    final first = data.serviceIds.first;
    final second = data.serviceIds[1];

    await s.users.updateAssignment(
      StaffAssignment(
        accountId: issued.accountId,
        roleId: doctor,
        unitIds: {second},
      ),
    );
    var member = (await s.users.readStaff(issued.accountId)).selected;
    expect(member.roleIds, [doctor]);
    expect(member.unitIds, [second]);
    expect(member.line, contains('Médecin'));

    // Revenir au service d'origine réactive l'ancien lien.
    await s.users.updateAssignment(
      StaffAssignment(
        accountId: issued.accountId,
        roleId: doctor,
        unitIds: {first, second},
      ),
    );
    member = (await s.users.readStaff(issued.accountId)).selected;
    expect(member.unitIds.toSet(), {first, second});
    final db = s.t.manager.db;
    final links = await (db.select(
      db.accountUnits,
    )..where((u) => u.accountId.equals(issued.accountId))).get();
    expect(links, hasLength(2));
  });

  test('le rôle du propriétaire ne change pas', () async {
    final data = await s.users.readStaff(null);
    expect(
      () => s.users.updateAssignment(
        StaffAssignment(
          accountId: s.ownerId,
          roleId: data.roleIds.first,
          unitIds: const {},
        ),
      ),
      throwsA(isA<StaffActionException>()),
    );
  });
}
