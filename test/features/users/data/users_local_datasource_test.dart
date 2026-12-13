import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_exceptions.dart';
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

  test("crée un compte à activer, puis la personne l'active", () async {
    final issued = await createNurse();
    expect(issued.code, hasLength(6));
    expect(issued.username, endsWith('-bnouveau'));
    expect(issued.validity, 'Valable 7 jours');

    final data = await s.users.readStaff(issued.accountId);
    expect(data.selected.isPending, isTrue);
    expect(data.selected.line, contains('Infirmier'));
    expect(data.pendingTitle, 'Compte à activer');

    // Le code n'est jamais enregistré en clair.
    final db = s.t.manager.db;
    final ops = await db.select(db.ops).get();
    expect(ops.any((o) => o.changesJson.contains(issued.code)), isFalse);

    // Simule la copie installée sur le téléphone enrôlé pour Bob.
    await db.customStatement('UPDATE devices SET account_id=? WHERE id=?', [
      issued.accountId,
      s.t.context.value.deviceId,
    ]);
    await s.auth.signOut();
    final invited = await s.auth.checkInvite(issued.code);
    expect(invited.fullName, 'Nouveau Bob');
    final session = await s.auth.activate(issued.code, 'Nouveau123');
    expect(session.roleLabel, 'Infirmier');
  });

  test('homonyme : identifiant suivant', () async {
    final first = await createNurse();
    final second = await createNurse();
    expect(second.username, '${first.username}2');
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
    expect((await s.auth.checkInvite(second.code)).fullName, 'Nouveau Bob');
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
