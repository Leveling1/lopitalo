import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/owner_copy_installer_impl.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';
import 'package:lopitalo/features/establishment/data/templates/general_hospital_template.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';

import '../../../core/database/test_database.dart';

/// Inscription fictive (données inventées).
EstablishmentSetup fakeSetup() {
  final initial = GeneralHospitalTemplate.template.initial;
  return initial.copyWith(
    name: 'Hôpital de Test',
    city: 'Ville fictive',
    services: [
      initial.services.first.copyWith(
        rooms: const [
          RoomSetup(name: 'Salle A', prefix: 'A', beds: ['A1', 'A2']),
        ],
      ),
      ...initial.services.skip(1),
    ],
    owner: initial.owner.copyWith(
      lastName: 'Testeur',
      firstName: 'Alice',
      email: 'alice@exemple.test',
      password: 'MotDePasse1',
    ),
  );
}

/// Copie fictive telle que `create_establishment` la laisse sur le serveur :
/// services tous « de soins », droits simplifiés, aucun catalogue.
Map<String, dynamic> fakeServerCopy({bool configured = false}) {
  const eid = '00000000-0000-4000-8000-000000000001';
  const owner = '00000000-0000-4000-8000-000000000002';
  const role = '00000000-0000-4000-8000-000000000003';
  const lab = '00000000-0000-4000-8000-000000000004';
  const stamp = 'bootstrap:2026-12-01';
  Map<String, dynamic> row(String id, Map<String, dynamic> values) => {
    'id': id,
    'establishment_id': eid,
    'created_at': '2026-12-01T00:00:00Z',
    'updated_at': stamp,
    ...values,
  };
  return {
    'schema_version': 1,
    'establishment_id': eid,
    'account_id': owner,
    'tables': {
      'establishments': [
        row(eid, {
          'code': 'codefictif',
          'name': 'Hôpital de Test',
          'type': 'Hôpital',
          'timezone': 'Africa/Kinshasa',
          'locale': 'fr',
          'status': 'active',
          'owner_account_id': owner,
        }),
      ],
      'accounts': [
        row(owner, {
          'username': 'owner-fictif',
          'last_name': 'Testeur',
          'first_name': 'Alice',
          'email': 'alice@exemple.test',
          'is_owner': true,
          'status': 'active',
        }),
      ],
      'units': [
        row(lab, {'kind': 'care', 'name': 'Laboratoire', 'sort_order': 0}),
      ],
      'roles': [
        row(role, {
          'name': 'Administrateur',
          'scope': 'establishment',
          'is_system': false,
          'sort_order': 0,
        }),
      ],
      'role_permissions': [
        row('00000000-0000-4000-8000-000000000005', {
          'role_id': role,
          'permission_code': 'staff.manage',
        }),
      ],
      if (configured)
        'account_roles': [
          row('00000000-0000-4000-8000-000000000006', {
            'account_id': owner,
            'role_id': role,
          }),
        ],
    },
  };
}

void main() {
  late TestDatabase t;
  late EstablishmentLocalDataSource source;
  late CurrentAccountHolder current;

  setUp(() async {
    t = await TestDatabase.create();
    await t.manager.destroy();
    t.context.clear();
    current = CurrentAccountHolder();
    final accounts = AccountDirectory(t.manager);
    source = EstablishmentLocalDataSource(
      manager: t.manager,
      keys: t.keys,
      writer: t.writer,
      sessions: LocalSessionStore(t.manager, t.context),
      accounts: accounts,
      current: current,
      hasher: const PasswordHasher(params: Argon2Params.fastForTests),
      platform: 'android',
      copies: OwnerCopyInstallerImpl(t.manager, t.writer),
    );
  });
  tearDown(() async => t.dispose());

  test('crée tout l’établissement hors ligne et ouvre la session', () async {
    final (result, session) = await source.register(fakeSetup());
    final db = t.manager.db;

    expect(result.ownerUsername, 'alice@exemple.test');
    final owner = await db.select(db.accounts).getSingle();
    expect(owner.username, 'alice@exemple.test');
    expect(owner.email, owner.username);
    expect(session.establishmentName, 'Hôpital de Test');
    expect(session.workspace, WorkspaceKind.direction);
    expect(current.value.can(Permissions.usersManage), isTrue);
    expect(current.value.wholeEstablishment, isTrue);

    expect(await db.select(db.units).get(), hasLength(5));
    final gynecology = await (db.select(
      db.units,
    )..where((u) => u.name.equals('Gynéco-obstétrique'))).getSingle();
    expect(gynecology.kind, 'care');
    expect(gynecology.shortName, 'Gynéco-obst.');
    expect(await db.select(db.beds).get(), hasLength(2));
    expect(await db.select(db.roles).get(), hasLength(5));
    expect(await db.select(db.vitalParameters).get(), isNotEmpty);
    expect(await db.select(db.examTypes).get(), isNotEmpty);
    final device = await db.select(db.devices).getSingle();
    expect(device.publicKey, await t.keys.publicKey());

    // Toutes les lignes appartiennent au même établissement.
    final establishment = await db.select(db.establishments).getSingle();
    final others = await db
        .customSelect(
          'SELECT count(*) AS n FROM ops WHERE establishment_id != ?',
          variables: [Variable(establishment.id)],
        )
        .getSingle();
    expect(others.data['n'], 0);
  });

  test('normalise l’e-mail utilisé comme identifiant administrateur', () async {
    final setup = fakeSetup();
    final (result, _) = await source.register(
      setup.copyWith(
        owner: setup.owner.copyWith(email: ' Alice@Exemple.Test '),
      ),
    );
    expect(result.ownerUsername, 'alice@exemple.test');
    final owner = await t.manager.db.select(t.manager.db.accounts).getSingle();
    expect(owner.username, result.ownerUsername);
    expect(owner.email, result.ownerUsername);
  });

  test("refuse d'écraser un établissement déjà rattaché", () async {
    await source.register(fakeSetup());
    expect(
      () => source.register(fakeSetup()),
      throwsA(isA<AlreadyEnrolledException>()),
    );
  });

  test('garde les identifiants du serveur et complète ce qui manque', () async {
    final copy = fakeServerCopy();
    final (_, session) = await source.register(fakeSetup(), serverCopy: copy);
    final db = t.manager.db;

    expect(session.establishmentName, 'Hôpital de Test');
    expect(current.value.can(Permissions.usersManage), isTrue);
    expect(current.value.wholeEstablishment, isTrue);
    expect(
      (await db.select(db.establishments).getSingle()).id,
      copy['establishment_id'],
    );
    expect((await db.select(db.accounts).getSingle()).id, copy['account_id']);

    // Le laboratoire du serveur est complété, pas créé une deuxième fois.
    final labs = await (db.select(
      db.units,
    )..where((u) => u.name.equals('Laboratoire'))).get();
    expect(labs.single.id, '00000000-0000-4000-8000-000000000004');
    expect(labs.single.kind, 'technical');
    final admin = await (db.select(
      db.roles,
    )..where((r) => r.name.equals('Administrateur'))).getSingle();
    expect(admin.isSystem, isTrue);
    expect(await db.select(db.roles).get(), hasLength(5));
    expect(await db.select(db.vitalParameters).get(), isNotEmpty);

    // L'ancien droit du serveur est retiré, et rien ne recrée une ligne reçue.
    final old = await (db.select(
      db.rolePermissions,
    )..where((r) => r.permissionCode.equals('staff.manage'))).getSingle();
    expect(old.deletedAt, isNotNull);
    final recreated = await db
        .customSelect(
          "SELECT count(*) AS n FROM ops WHERE action = 'insert' "
          "AND table_name IN ('establishments', 'accounts')",
        )
        .getSingle();
    expect(recreated.data['n'], 0);
  });

  test(
    'un établissement déjà réglé n’est pas écrasé par l’assistant',
    () async {
      await source.register(
        fakeSetup(),
        serverCopy: fakeServerCopy(configured: true),
      );
      final db = t.manager.db;
      expect(await db.select(db.units).get(), hasLength(1));
      expect(await db.select(db.roles).get(), hasLength(1));
    },
  );

  test(
    'une copie illisible ne laisse pas un téléphone à moitié inscrit',
    () async {
      final copy = fakeServerCopy();
      (copy['tables'] as Map).remove('establishments');
      await expectLater(
        source.register(fakeSetup(), serverCopy: copy),
        throwsA(anything),
      );
      final (_, session) = await source.register(
        fakeSetup(),
        serverCopy: fakeServerCopy(),
      );
      expect(session.establishmentName, 'Hôpital de Test');
    },
  );
}
