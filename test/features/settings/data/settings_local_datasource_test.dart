import 'dart:convert';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_local_datasource.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import '../settings_test_stack.dart';

void main() {
  late SettingsTestStack s;
  setUp(() async => s = await SettingsTestStack.create());
  tearDown(() => s.dispose());
  test('lit les catalogues et la configuration de SQLite', () async {
    final data = await s.source.readSettingsData();
    expect(data.establishment, 'Hôpital de Test');
    expect(data.levels, isNotEmpty);
    expect(data.levels.first.delay, isNot(contains(r'${')));
    expect(data.roleItems, isNotEmpty);
    expect(data.dayShiftHour, 6);
    expect(data.nightShiftHour, 18);
    expect(data.securitySettings, contains('security.lock_after_min'));
    expect(data.textSize, 0);
    expect(data.groups.first.entries.first.label, 'Verrou du téléphone');
  });
  test(
    'exclut les lignes supprimées et celles des autres établissements',
    () async {
      final writer = s.clinic.t.writer;
      final context = s.clinic.t.context;
      final own = context.value;
      final first = (await s.source.readSettingsData()).levels.first;
      await writer.delete('priority_levels', first.id);
      context.value = DeviceContext(
        establishmentId: 'autre-etablissement',
        deviceId: own.deviceId,
        deviceCode: own.deviceCode,
        accountId: own.accountId,
      );
      final foreign = await writer.insert('priority_levels', {
        'name': 'Invisible',
        'tone': 'urgent',
      });
      await writer.insert('roles', {
        'name': 'Invisible',
        'scope': 'establishment',
      });
      await writer.insert('establishment_settings', {
        'key': 'security.invisible',
        'value_json': '99',
      });
      context.value = own;
      final data = await s.source.readSettingsData();
      expect(
        data.levels.any((l) => l.id == first.id || l.id == foreign),
        isFalse,
      );
      expect(data.roles, isNot(contains('Invisible')));
      expect(data.securitySettings, isNot(contains('security.invisible')));
      await expectLater(
        s.source.savePriority(
          AlarmLevel(
            'Interdit',
            PriorityTone.watch,
            '10 min',
            id: foreign,
            delayMinutes: 10,
          ),
        ),
        throwsA(isA<SettingsActionException>()),
      );
    },
  );
  test(
    'une priorité écrit un journal signé et notifie après la validation',
    () async {
      final old = (await s.source.readSettingsData()).levels.first;
      final changed = s.clinic.clinical.changes.first;
      await s.source.savePriority(
        AlarmLevel(
          'Niveau modifié',
          PriorityTone.watch,
          '75 min',
          id: old.id,
          delayMinutes: 75,
        ),
      );
      expect(await changed, ClinicalChange.data);
      final row = await (s.clinic.t.manager.db.select(
        s.clinic.t.manager.db.priorityLevels,
      )..where((p) => p.id.equals(old.id))).getSingle();
      expect(row.name, 'Niveau modifié');
      expect(row.tone, 'watch');
      expect(row.defaultUnseenDelayMin, 75);
      final op =
          (await s.clinic.t.manager.db.select(s.clinic.t.manager.db.ops).get())
              .last;
      expect(op.signature, isNotEmpty);
      expect(op.targetTable, 'priority_levels');
      expect(
        jsonDecode(op.changesJson),
        containsPair('default_unseen_delay_min', 75),
      );
      await s.source.savePriority(
        AlarmLevel('Sans délai', PriorityTone.standard, 'Aucune', id: old.id),
      );
      expect(
        (await s.source.readSettingsData()).levels.first.delayMinutes,
        isNull,
      );
    },
  );
  test(
    'ajoute et retire des permissions par le journal, puis recharge les droits',
    () async {
      await s.source.saveRole(
        const SettingsRole(
          id: '',
          name: 'Rôle de test',
          permissions: {Permissions.patientRead, Permissions.vitalsWrite},
        ),
      );
      final role = (await s.source.readSettingsData()).roleItems.firstWhere(
        (r) => r.name == 'Rôle de test',
      );
      await s.source.saveRole(
        role.copyWith(
          name: 'Rôle modifié',
          permissions: {Permissions.patientRead, Permissions.careWrite},
        ),
      );
      final updated = (await s.source.readSettingsData()).roleItems.firstWhere(
        (r) => r.id == role.id,
      );
      expect(updated.name, 'Rôle modifié');
      expect(updated.permissions, {
        Permissions.patientRead,
        Permissions.careWrite,
      });
      final db = s.clinic.t.manager.db;
      final removed =
          await (db.select(db.rolePermissions)..where(
                (p) =>
                    p.roleId.equals(role.id) &
                    p.permissionCode.equals(Permissions.vitalsWrite),
              ))
              .getSingle();
      expect(removed.deletedAt, isNotNull);
      final ops =
          await (db.select(db.ops)..where(
                (o) =>
                    o.targetTable.equals('role_permissions') &
                    o.action.equals('delete'),
              ))
              .get();
      expect(ops.any((o) => o.rowId == removed.id), isTrue);
      expect(s.clinic.current.value.can(Permissions.usersManage), isTrue);
    },
  );
  test('protège le rôle système sans écriture partielle', () async {
    final role = (await s.source.readSettingsData()).roleItems.firstWhere(
      (r) => r.isSystem,
    );
    final db = s.clinic.t.manager.db;
    final before = (await db.select(db.ops).get()).length;
    final result = await s.repository.saveRole(role.copyWith(permissions: {}));
    expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
    expect((await db.select(db.ops).get()).length, before);
  });
  test(
    'la taille survit à une réouverture et ne crée aucune opération',
    () async {
      final db = s.clinic.t.manager.db;
      final before = (await db.select(db.ops).get()).length;
      await s.source.setTextSize(2);
      await s.clinic.t.manager.close();
      await s.clinic.t.manager.open();
      expect((await s.source.readSettingsData()).textSize, 2);
      expect(
        (await s.clinic.t.manager.db.select(s.clinic.t.manager.db.ops).get())
            .length,
        before,
      );
      expect(AppDatabase.localOnlyTables, contains('local_session'));
    },
  );
  test(
    'les heures sont insérées ou mises à jour dans une transaction journalisée',
    () async {
      final db = s.clinic.t.manager.db;
      final old = await (db.select(
        db.establishmentSettings,
      )..where((r) => r.key.equals('care.night_shift_start_hour'))).getSingle();
      await s.clinic.t.writer.delete('establishment_settings', old.id);
      await s.source.saveShiftHours(7, 19);
      final data = await s.source.readSettingsData();
      expect(data.dayShiftHour, 7);
      expect(data.nightShiftHour, 19);
      final rows =
          await (db.select(db.establishmentSettings)..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.key.equals('care.night_shift_start_hour'),
              ))
              .get();
      expect(rows, hasLength(1));
      expect(rows.single.id, old.id);
    },
  );
  test('migration v1 : conserve la session, ajoute le réglage local', () async {
    final db = s.clinic.t.manager.db;
    final account = s.clinic.current.value.accountId;
    await db.customStatement('ALTER TABLE local_session DROP COLUMN text_size');
    await db.customStatement('PRAGMA user_version = 1');
    await s.clinic.t.manager.close();
    final migrated = await s.clinic.t.manager.open();
    final session = await migrated.select(migrated.localSession).getSingle();
    expect(session.accountId, account);
    expect(session.textSize, 0);
    expect((await s.source.readSettingsData()).levels, isNotEmpty);
  });
  test('le lot de priorités est annulé si une ligne est introuvable', () async {
    final before = (await s.source.readSettingsData()).levels.first;
    final db = s.clinic.t.manager.db;
    final count = (await db.select(db.ops).get()).length;
    await expectLater(
      s.source.savePriorities([
        AlarmLevel(
          'Ne doit pas rester',
          PriorityTone.urgent,
          '',
          id: before.id,
        ),
        const AlarmLevel('Absent', PriorityTone.watch, '', id: 'absent'),
      ]),
      throwsA(isA<SettingsActionException>()),
    );
    expect((await s.source.readSettingsData()).levels.first, before);
    expect((await db.select(db.ops).get()).length, count);
  });
  test(
    'le dernier gestionnaire actif ne peut pas perdre users.manage',
    () async {
      final writer = s.clinic.t.writer;
      final db = s.clinic.t.manager.db;
      final id = await writer.insert('roles', {
        'name': 'Gestionnaire fictif',
        'scope': 'establishment',
      });
      await writer.insert('account_roles', {
        'account_id': s.clinic.current.value.accountId,
        'role_id': id,
      });
      final prior =
          await (db.select(db.rolePermissions)..where(
                (p) =>
                    p.permissionCode.equals(Permissions.usersManage) &
                    p.deletedAt.isNull(),
              ))
              .get();
      for (final p in prior) {
        await writer.delete('role_permissions', p.id);
      }
      await writer.insert('role_permissions', {
        'role_id': id,
        'permission_code': Permissions.usersManage,
      });
      final before = (await db.select(db.ops).get()).length;
      final result = await s.repository.saveRole(
        SettingsRole(id: id, name: 'Refusé', permissions: {}),
      );
      expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
      final role = (await s.source.readSettingsData()).roleItems.firstWhere(
        (r) => r.id == id,
      );
      expect(role.name, 'Gestionnaire fictif');
      expect(role.permissions, contains(Permissions.usersManage));
      expect((await db.select(db.ops).get()).length, before);
    },
  );
  test(
    'le changement de rôle actualise immédiatement le compte connecté',
    () async {
      final writer = s.clinic.t.writer;
      final roleId = await writer.insert('roles', {
        'name': 'Gestionnaire de test',
        'scope': 'establishment',
      });
      for (final code in [Permissions.usersManage, Permissions.patientRead]) {
        await writer.insert('role_permissions', {
          'role_id': roleId,
          'permission_code': code,
        });
      }
      final account = await writer.insert('accounts', {
        'username': 'TEST-gestionnaire',
        'last_name': 'Fictif',
        'first_name': 'Compte',
        'status': 'active',
      });
      await writer.insert('account_roles', {
        'account_id': account,
        'role_id': roleId,
      });
      s.clinic.current.value = await AccountDirectory(
        s.clinic.t.manager,
      ).loadAccount(account);
      s.clinic.t.context.value = s.clinic.t.context.value.withAccount(account);
      final result = await s.saveRole(
        SettingsRole(
          id: roleId,
          name: 'Gestionnaire modifié',
          description: 'Description fictive',
          scope: RoleScopes.ownUnits,
          permissions: {Permissions.usersManage},
        ),
      );
      expect(result.isRight(), isTrue);
      expect(s.clinic.current.value.can(Permissions.patientRead), isFalse);
      expect(s.clinic.current.value.can(Permissions.usersManage), isTrue);
      final role = (await s.source.readSettingsData()).roleItems.firstWhere(
        (r) => r.id == roleId,
      );
      expect(role.description, 'Description fictive');
      expect(role.scope, RoleScopes.ownUnits);
    },
  );
  test('recocher une permission réactive sa ligne, sans doublon', () async {
    await s.source.saveRole(
      const SettingsRole(
        id: '',
        name: 'Rôle réactivé',
        permissions: {Permissions.patientRead},
      ),
    );
    final role = (await s.source.readSettingsData()).roleItems.firstWhere(
      (r) => r.name == 'Rôle réactivé',
    );
    final db = s.clinic.t.manager.db;
    final before = await (db.select(
      db.rolePermissions,
    )..where((p) => p.roleId.equals(role.id))).getSingle();
    await s.source.saveRole(role.copyWith(permissions: {}));
    await s.source.saveRole(role);
    final after = await (db.select(
      db.rolePermissions,
    )..where((p) => p.roleId.equals(role.id))).getSingle();
    expect(after.id, before.id);
    expect(after.deletedAt, isNull);
    final restored =
        await (db.select(db.ops)..where(
              (o) => o.rowId.equals(before.id) & o.action.equals('update'),
            ))
            .getSingle();
    expect(jsonDecode(restored.changesJson), containsPair('deleted_at', null));
    expect(restored.signature, isNotEmpty);
  });
}
