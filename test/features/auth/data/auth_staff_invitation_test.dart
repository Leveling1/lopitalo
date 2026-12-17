import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_local_datasource.dart';
import 'package:lopitalo/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/settings_usecases.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import '../../patients/patients_test_stack.dart';
import 'package:lopitalo/features/sync/data/local_engine/journal_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/establishment_code.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/security/device_lock.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/invite_claim_store.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/auth_remote_datasource.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/staff_invite_remote_datasource.dart';
import 'package:lopitalo/features/auth/data/models/owner_bootstrap.dart';
import 'package:lopitalo/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import '../../../core/database/test_database.dart';
import '../../users/staff_test_stack.dart';
import 'owner_bootstrap_fixture.dart';

const _staffId = '00000000-0000-0000-0000-000000000006';
const _roleId = '00000000-0000-0000-0000-000000000007';
const _preview = InvitedAccount(
  initials: 'FI',
  fullName: 'Fictif Invitation',
  roleLabel: 'Rôle fictif',
  serviceName: 'Service fictif',
  identifier: 'FICTIF-invite',
  inviteCode: 'FICT12',
  establishment: EstablishmentRef(name: 'Établissement fictif', place: 'Test'),
);

Map<String, dynamic> _snapshot() {
  final json = fakeOwnerBootstrapJson();
  json['account_id'] = _staffId;
  final tables = json['tables'] as Map;
  final account = (tables['accounts'] as List).single as Map<String, dynamic>;
  account.addAll({
    'id': _staffId,
    'username': 'FICTIF-invite',
    'contact_phone': '+243000000001',
    'is_owner': false,
    'email': null,
    'auth_provider_id': null,
    'activation_attempts': 0,
  });
  Map<String, dynamic> row(String id) => {
    'id': id,
    'establishment_id': fakeEstablishmentId,
    'created_at': '2026-12-01T00:00:00Z',
    'updated_at': 'test:invitation',
    'deleted_at': null,
  };
  tables['roles'] = [
    {
      ...row(_roleId),
      'name': 'Rôle fictif',
      'scope': 'own_units',
      'is_system': false,
    },
  ];
  tables['account_roles'] = [
    {
      ...row('00000000-0000-0000-0000-000000000008'),
      'account_id': _staffId,
      'role_id': _roleId,
    },
  ];
  tables['role_permissions'] = [
    {
      ...row('00000000-0000-0000-0000-000000000009'),
      'role_id': _roleId,
      'permission_code': Permissions.patientRead,
    },
  ];
  return json;
}

class _Owner implements AuthRemoteDataSource {
  @override
  Future<OwnerBootstrap> signInOwner(String email, String password) =>
      throw StateError('Aucun accès propriétaire attendu.');
}

class _Invite implements StaffInviteRemoteDataSource {
  int checks = 0;
  int claims = 0;
  bool offline = false;
  Map<String, dynamic> json = _snapshot();
  final List<String> requestIds = [];
  @override
  Future<InvitedAccount> check(String code) async {
    checks++;
    if (offline) {
      throw ConnectionExeption(
        message: 'Internet nécessaire à la première activation.',
      );
    }
    return _preview;
  }

  @override
  Future<OwnerBootstrap> claim(String code, String requestId) async {
    claims++;
    requestIds.add(requestId);
    if (offline) throw ConnectionExeption(message: 'Réponse interrompue.');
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
  late CurrentAccountHolder current;
  late AuthLocalDataSource local;
  late _Invite remote;
  late AuthRepositoryImpl repo;
  AuthRepositoryImpl repository() => AuthRepositoryImpl(
    local,
    _Owner(),
    platform: 'android',
    invites: remote,
    claims: InviteClaimStore(t.secrets, t.keys),
  );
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
    remote = _Invite();
    repo = repository();
  });
  tearDown(() => t.dispose());

  test('la vraie copie d’invitation permet la connexion par nom complet '
      'après activation sur un appareil vierge', () async {
    final admin = await StaffTestStack.create();
    addTearDown(admin.dispose);
    final data = await admin.users.readStaff(null);
    final issued = await admin.users.createAccount(
      NewStaff(
        lastName: 'Fictif',
        middleName: 'Postnom',
        firstName: 'Invitation',
        phone: '+243810000001',
        roleId: data.roleIds[1],
        unitIds: {data.serviceIds.first},
      ),
    );
    final renewed = await admin.users.issueCode(issued.accountId);
    final snapshot = await admin.users.invitationSnapshot(issued.accountId);
    final db = admin.t.manager.db;
    final device = await db.select(db.devices).getSingle();
    final history = (await db.select(db.ops).get())
        .where((op) => op.rowId == issued.accountId)
        .map(JournalStore.operation)
        .toList();
    expect(history, hasLength(2));
    await admin.t.manager.close();
    // Seule la consommation serveur est simulée ; l’export et l’import
    // utilisent les vrais datasources des deux appareils.
    remote.json = Map<String, dynamic>.from(snapshot);
    final account =
        ((remote.json['tables'] as Map)['accounts'] as List).single as Map;
    account['status'] = 'active';
    account['activated_at'] = DateTime.now().toUtc().toIso8601String();
    const name = 'FICTIF POSTNOM INVITATION';
    expect(issued.loginIdentifier, name);
    final activated = await repo.activate(renewed.code, 'Fictif12345');
    expect(activated.isRight(), isTrue, reason: activated.toString());
    // La première page rejoue la création et la réémission du code.
    // La confirmation d'activation peut arriver sur une autre page.
    final staffDb = t.manager.db;
    await staffDb.into(staffDb.devices).insert(device);
    expect((await local.readAccessContext()).lastIdentifier, name);
    await JournalStore(
      staffDb,
      device.establishmentId,
    ).receive(history, trustedServer: true);
    expect((await local.currentSession()).fullName, contains('Fictif'));
    await local.signOut();
    await t.manager.close();
    t.context.clear();
    current.clear();
    remote.offline = true;
    expect((await local.readAccessContext()).lastIdentifier, name);
    final signedIn = await repo.signIn(
      'fictif postnom invitation',
      'Fictif12345',
      establishmentCode: issued.establishmentCode,
    );
    expect(signedIn.isRight(), isTrue, reason: signedIn.toString());
    await local.signOut();
    expect(
      (await repo.signIn(
        '+243 810 000 001',
        'Fictif12345',
        establishmentCode: issued.establishmentCode,
      )).isLeft(),
      isTrue,
    );
    expect((await local.readAccessContext()).lastIdentifier, name);
  });

  test(
    'au retour du personnel, les formulaires affichent les réglages synchronisés du service',
    () async {
      final admin = await StaffTestStack.create();
      addTearDown(admin.dispose);
      final staff = await admin.users.readStaff(null);
      final serviceId = staff.serviceIds.first;
      final issued = await admin.users.createAccount(
        NewStaff(
          lastName: 'Fictif',
          firstName: 'Soignant',
          phone: null,
          roleId: staff.roleIds[1],
          unitIds: {serviceId},
        ),
      );
      remote.json = Map<String, dynamic>.from(
        await admin.users.invitationSnapshot(issued.accountId),
      );
      final account =
          ((remote.json['tables'] as Map)['accounts'] as List).single as Map;
      account['status'] = 'active';
      expect(
        (await repo.activate(issued.code, 'Fictif12345')).isRight(),
        isTrue,
      );
      await local.signOut();

      final adminDb = admin.t.manager.db;
      final before = (await adminDb.select(adminDb.ops).get())
          .map((op) => op.id)
          .toSet();
      final clinical = ClinicalContext()..unitId = serviceId;
      final save = SaveSettingsService(
        SettingsRepositoryImpl(
          SettingsLocalDataSource(
            manager: admin.t.manager,
            writer: admin.t.writer,
            current: admin.current,
            context: clinical,
          ),
        ),
        admin.current,
      );
      for (final edit in [
        SettingsServiceFieldEdit(
          serviceId,
          ServiceFieldKind.vital,
          const ServiceField(code: 'temp', label: 'Température révisée'),
          measurementUnit: '°F',
        ),
        SettingsServiceFieldEdit(
          serviceId,
          ServiceFieldKind.followup,
          const ServiceField(code: '', label: 'Rubrique partagée fictive'),
        ),
      ]) {
        expect((await save(edit)).isRight(), isTrue);
      }
      final admission = await PatientsLocalDataSource(
        manager: admin.t.manager,
        writer: admin.t.writer,
        reader: ClinicalReader(admin.t.manager, clinical, admin.current),
        context: clinical,
        device: admin.t.context,
        current: admin.current,
        sessions: LocalSessionStore(admin.t.manager, admin.t.context),
      ).admit(fakeAdmission());

      final device = await adminDb.select(adminDb.devices).getSingle();
      final staffDb = t.manager.db;
      await staffDb.into(staffDb.devices).insert(device);
      // Le transport serveur est simulé. Les opérations signées sont reçues
      // et appliquées dans la base du soignant par le journal réel.
      await JournalStore(staffDb, device.establishmentId).receive(
        (await adminDb.select(adminDb.ops).get())
            .where((op) => !before.contains(op.id))
            .map(JournalStore.operation)
            .toList(),
        trustedServer: true,
      );

      remote.offline = true;
      final signedIn = await repo.signIn(
        issued.loginIdentifier,
        'Fictif12345',
        establishmentCode: issued.establishmentCode,
      );
      expect(signedIn.isRight(), isTrue, reason: signedIn.toString());
      expect(current.value.can(Permissions.settingsManage), isFalse);
      final staffClinical = ClinicalContext();
      final reader = ClinicalReader(t.manager, staffClinical, current);
      final patients = PatientsLocalDataSource(
        manager: t.manager,
        writer: t.writer,
        reader: reader,
        context: staffClinical,
        device: t.context,
        current: current,
        sessions: LocalSessionStore(t.manager, t.context),
      );
      final file = (await patients.readData(admission)).selected!;
      expect(
        file.clinicalSections.map((s) => s.label),
        contains('Rubrique partagée fictive'),
      );
      staffClinical.openPatient(file.patientId, admissionId: admission);
      final vitals = await VitalsLocalDataSource(
        manager: t.manager,
        writer: t.writer,
        reader: reader,
        context: staffClinical,
        current: current,
      ).readData();
      final temperature = vitals.inputs.firstWhere(
        (f) => ServiceField.fieldCode(f.code) == 'temp',
      );
      expect(temperature.label, 'Température révisée');
      expect(temperature.unit, '°F');
    },
  );

  test('nouveau code pas encore reçu : synchronise avant de refuser', () async {
    final admin = await StaffTestStack.create();
    addTearDown(admin.dispose);
    final data = await admin.users.readStaff(null);
    Future<IssuedCode> create() => admin.users.createAccount(
      NewStaff(
        lastName: 'Fictif',
        firstName: 'Invitation',
        phone: null,
        roleId: data.roleIds[1],
        unitIds: const {},
      ),
    );
    final first = await create();
    await admin.t.manager.db.customStatement(
      'UPDATE devices SET account_id=?',
      [first.accountId],
    );
    await admin.auth.signOut();
    late IssuedCode fresh;
    var syncs = 0;
    final attached = AuthRepositoryImpl(
      admin.auth,
      _Owner(),
      platform: 'android',
      refresh: () async {
        syncs++;
        fresh = await admin.users.issueCode(first.accountId);
      },
    );
    // Le code saisi est inconnu : une seule synchronisation, puis refus.
    expect((await attached.checkInvite('ZZZZZZ')).isLeft(), isTrue);
    expect(syncs, 1);
    expect((await attached.checkInvite(fresh.code)).isRight(), isTrue);
    expect(syncs, 1);
  });

  test(
    'homonymes avec un numéro partagé : le nom prérempli permet la reprise',
    () async {
      final activation = await repo.activate('FICT12', 'Fictif12345');
      expect(activation.isRight(), isTrue);
      final account = await t.manager.db
          .select(t.manager.db.accounts)
          .getSingle();
      await t.writer.insert('accounts', {
        'username': 'TEST-autre',
        'last_name': account.lastName,
        'first_name': account.firstName,
        'middle_name': account.middleName,
        'contact_phone': account.contactPhone,
      });
      await local.signOut();
      await t.manager.close();
      t.context.clear();
      current.clear();
      remote.offline = true;

      final access = await local.readAccessContext();
      expect(access.lastIdentifier, 'FICTIF TEST');
      final signedIn = await repo.signIn(
        access.lastIdentifier,
        'Fictif12345',
        establishmentCode: EstablishmentCode.of(fakeEstablishmentId),
      );
      expect(signedIn.isRight(), isTrue, reason: signedIn.toString());
      expect(current.value.accountId, account.id);
    },
  );

  test(
    'premier code : prévisualisation distante sans rattachement prématuré',
    () async {
      final checked = await repo.checkInvite('FICT12');
      expect(checked.getOrElse(() => throw StateError('échec')), _preview);
      expect(t.context.hasValue, isFalse);
      expect(await t.manager.exists(), isFalse);
    },
  );

  test(
    'activation : même établissement, seuls les droits attribués, puis connexion hors ligne',
    () async {
      final activated = await repo.activate('FICT12', 'Fictif12345');
      expect(activated.isRight(), isTrue, reason: activated.toString());
      expect(t.context.value.establishmentId, fakeEstablishmentId);
      expect(t.context.value.accountId, _staffId);
      expect(current.value.isOwner, isFalse);
      expect(current.value.can(Permissions.patientRead), isTrue);
      expect(current.value.can(Permissions.usersManage), isFalse);
      final db = t.manager.db;
      expect(
        (await db.select(db.accounts).getSingle()).username,
        'FICTIF-invite',
      );
      expect((await db.select(db.devices).getSingle()).accountId, _staffId);
      await local.signOut();
      await t.manager.close();
      t.context.clear();
      current.clear();
      remote.offline = true;
      final account = await t.manager.open().then(
        (db) => db.select(db.accounts).getSingle(),
      );
      final offline = await repo.signIn(
        '${account.lastName} ${account.firstName}',
        'Fictif12345',
        establishmentCode: EstablishmentCode.of(fakeEstablishmentId),
      );
      expect(offline.isRight(), isTrue);
      expect(
        (await local.readAccessContext()).lastIdentifier,
        '${account.lastName} ${account.firstName}'.toUpperCase(),
      );
      expect(remote.claims, 1);
      expect(remote.checks, 0);
    },
  );

  test(
    'hors ligne : erreur exploitable, aucun rattachement ni base installée',
    () async {
      remote.offline = true;
      final result = await repo.checkInvite('FICT12');
      expect(result.swap().toOption().toNullable(), isA<ConnectionFailure>());
      expect(t.context.hasValue, isFalse);
      expect(await t.manager.exists(), isFalse);
    },
  );

  test(
    'réponse perdue : conserve le même identifiant secret après redémarrage',
    () async {
      remote.offline = true;
      expect((await repo.activate('FICT12', 'Fictif12345')).isLeft(), isTrue);
      repo = repository();
      remote.offline = false;
      expect((await repo.activate('FICT12', 'Fictif12345')).isRight(), isTrue);
      expect(remote.requestIds[0], remote.requestIds[1]);
    },
  );

  test(
    'l’effacement de sécurité empêche de reprendre une ancienne activation',
    () async {
      final claims = InviteClaimStore(t.secrets, t.keys);
      final original = await claims.requestId('FICT12');
      expect(await claims.requestId('FICT12'), original);
      await t.keys.destroy();
      expect(await claims.requestId('FICT12'), isNot(original));
      await claims.complete('FICT12');
      expect(await claims.requestId('FICT12'), isNot(original));
    },
  );

  test('copie sans rôle : refus sans créer de rôle administrateur', () async {
    (remote.json['tables'] as Map)['account_roles'] = <Map<String, dynamic>>[];
    expect((await repo.activate('FICT12', 'Fictif12345')).isLeft(), isTrue);
    expect(t.context.hasValue, isFalse);
    expect(await t.manager.db.select(t.manager.db.accounts).get(), isEmpty);
  });

  test(
    'copie d’un autre établissement : transaction entièrement annulée',
    () async {
      ((remote.json['tables'] as Map)['units'] as List)
              .first['establishment_id'] =
          'autre';
      expect((await repo.activate('FICT12', 'Fictif12345')).isLeft(), isTrue);
      expect(t.context.hasValue, isFalse);
      expect(await t.manager.db.select(t.manager.db.accounts).get(), isEmpty);
    },
  );
}
