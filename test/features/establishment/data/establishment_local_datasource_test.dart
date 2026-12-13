import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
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
}
