import 'package:lopitalo/core/clinical/counted.dart';
import 'settings_services_store.dart';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/establishment_code.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/enums/enums.dart';
import '../../../domain/entities/settings_data.dart';

class SettingsActionException implements Exception {
  const SettingsActionException(this.message);
  final String message;
}

/// Les réglages partagés passent par le journal ; l'affichage reste local.
class SettingsLocalDataSource {
  SettingsLocalDataSource({
    required DatabaseManager manager,
    required LocalWriter writer,
    required CurrentAccountHolder current,
    required ClinicalContext context,
  }) : _manager = manager,
       _writer = writer,
       _current = current,
       _context = context;
  final DatabaseManager _manager;
  final LocalWriter _writer;
  final CurrentAccountHolder _current;
  final ClinicalContext _context;
  AppDatabase get _db => _manager.db;
  String get _establishment => _current.value.establishmentId;

  Future<SettingsData> readSettingsData() => _db.transaction(() async {
    final me = _current.value;
    final manage = me.can(Permissions.settingsManage);
    final users = me.can(Permissions.usersManage);
    final establishment =
        await (_db.select(
              _db.establishments,
            )..where((e) => e.id.equals(_establishment) & e.deletedAt.isNull()))
            .getSingle();
    final priorities = manage
        ? await (_db.select(_db.priorityLevels)
                ..where(
                  (p) =>
                      p.establishmentId.equals(_establishment) &
                      p.deletedAt.isNull(),
                )
                ..orderBy([
                  (p) => OrderingTerm.asc(p.sortOrder),
                  (p) => OrderingTerm.asc(p.id),
                ]))
              .get()
        : <PriorityLevelRow>[];
    final roles = users
        ? await (_db.select(_db.roles)
                ..where(
                  (r) =>
                      r.establishmentId.equals(_establishment) &
                      r.deletedAt.isNull(),
                )
                ..orderBy([
                  (r) => OrderingTerm.asc(r.sortOrder),
                  (r) => OrderingTerm.asc(r.id),
                ]))
              .get()
        : <RoleRow>[];
    final permissions = users
        ? await (_db.select(_db.rolePermissions)..where(
                (p) =>
                    p.establishmentId.equals(_establishment) &
                    p.deletedAt.isNull(),
              ))
              .get()
        : <RolePermissionRow>[];
    final settings = manage
        ? await (_db.select(_db.establishmentSettings)
                ..where(
                  (s) =>
                      s.establishmentId.equals(_establishment) &
                      s.deletedAt.isNull(),
                )
                ..orderBy([(s) => OrderingTerm.asc(s.key)]))
              .get()
        : <EstablishmentSettingRow>[];
    final session = await (_db.select(
      _db.localSession,
    )..where((s) => s.slot.equals(0))).getSingle();
    int hour(String key, int fallback) =>
        int.tryParse(
          settings.where((s) => s.key == key).firstOrNull?.valueJson ?? '',
        ) ??
        fallback;
    final groups = [
      const SettingGroup('Mon compte', [
        SettingEntry(
          SettingTopic.pin,
          'Verrou du téléphone',
          'Code, schéma ou biométrie',
        ),
        SettingEntry(SettingTopic.textSize, 'Taille du texte'),
        SettingEntry(SettingTopic.about, 'À propos', 'Sécurité'),
      ]),
      SettingGroup('Établissement', [
        // Demandé au personnel pour se connecter : visible par tous.
        SettingEntry(
          SettingTopic.info,
          "Code de l'établissement",
          EstablishmentCode.of(_establishment),
        ),
        if (users)
          SettingEntry(
            SettingTopic.roles,
            'Rôles et permissions',
            counted(roles.length, 'rôle'),
          ),
        if (manage) ...[
          SettingEntry(
            SettingTopic.priorities,
            'Priorités et alarmes',
            '${priorities.length} niveaux',
          ),
          const SettingEntry(SettingTopic.shifts, 'Heures de garde'),
        ],
        if (me.can(Permissions.organizationManage)) ...[
          const SettingEntry(SettingTopic.services, 'Services'),
          const SettingEntry(SettingTopic.structure, 'Salles et lits'),
        ],
      ]),
      SettingGroup('Cet appareil', [
        const SettingEntry(SettingTopic.sync, 'Synchronisation'),
        if (me.can(Permissions.auditRead))
          const SettingEntry(SettingTopic.history, 'Historique'),
      ]),
    ];
    return SettingsData(
      services: me.can(Permissions.organizationManage)
          ? await _services.read(withFields: manage)
          : const [],
      establishment: establishment.name,
      groups: groups,
      levels: [
        for (final p in priorities)
          AlarmLevel(
            p.name,
            PriorityTone.values.byName(p.tone),
            p.defaultUnseenDelayMin == null
                ? 'Aucune'
                : '${p.defaultUnseenDelayMin} min',
            id: p.id,
            delayMinutes: p.defaultUnseenDelayMin,
          ),
      ],
      roleItems: [
        for (final role in roles)
          SettingsRole(
            id: role.id,
            name: role.name,
            scope: role.scope,
            description: role.description ?? '',
            isSystem: role.isSystem,
            permissions: {
              for (final p in permissions)
                if (p.roleId == role.id) p.permissionCode,
            },
          ),
      ],
      textSize: session.textSize,
      dayShiftHour: hour('care.day_shift_start_hour', 6),
      nightShiftHour: hour('care.night_shift_start_hour', 18),
      securitySettings: {
        for (final s in settings)
          if (s.key.startsWith('security.')) s.key: s.valueJson,
      },
      canManageSettings: manage,
      canManageUsers: users,
    );
  });

  SettingsServicesStore get _services => SettingsServicesStore(
    manager: _manager,
    writer: _writer,
    current: _current,
    context: _context,
  );
  Future<void> saveService(SettingsService service) => _services.save(service);

  Future<void> saveServiceField(SettingsServiceFieldEdit edit) =>
      _services.saveField(edit);

  Future<void> savePriority(AlarmLevel level) => savePriorities([level]);

  Future<void> savePriorities(List<AlarmLevel> levels) async {
    if (levels.isEmpty) return;
    await _writer.transaction(() async {
      for (final level in levels) {
        final row =
            await (_db.select(_db.priorityLevels)..where(
                  (p) =>
                      p.id.equals(level.id) &
                      p.establishmentId.equals(_establishment) &
                      p.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (row == null) {
          throw const SettingsActionException('Niveau introuvable.');
        }
        await _writer.update('priority_levels', row.id, {
          'name': level.label.trim(),
          'tone': level.tone.name,
          'default_unseen_delay_min': level.delayMinutes,
        });
      }
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> saveRole(SettingsRole role) async {
    await _writer.transaction(() async {
      final row =
          await (_db.select(_db.roles)..where(
                (r) =>
                    r.id.equals(role.id) &
                    r.establishmentId.equals(_establishment) &
                    r.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (role.id.isNotEmpty && row == null) {
        throw const SettingsActionException('Rôle introuvable.');
      }
      if (row?.isSystem == true) {
        throw const SettingsActionException('Le rôle système est protégé.');
      }
      final id = row == null
          ? await _writer.insert('roles', {
              'name': role.name.trim(),
              'scope': role.scope,
              'description': role.description.trim(),
              'is_system': false,
            })
          : row.id;
      if (row != null) {
        await _writer.update('roles', id, {
          'name': role.name.trim(),
          'scope': role.scope,
          'description': role.description.trim(),
        });
      }
      final existing =
          await (_db.select(_db.rolePermissions)..where(
                (p) =>
                    p.roleId.equals(id) &
                    p.establishmentId.equals(_establishment),
              ))
              .get();
      // Retirer users.manage ne doit jamais laisser l'établissement sans gestionnaire actif.
      if (!role.permissions.contains(Permissions.usersManage)) {
        final links =
            await (_db.select(_db.accountRoles)..where(
                  (a) =>
                      a.establishmentId.equals(_establishment) &
                      a.deletedAt.isNull(),
                ))
                .get();
        final active =
            await (_db.select(_db.accounts)..where(
                  (a) =>
                      a.establishmentId.equals(_establishment) &
                      a.deletedAt.isNull() &
                      a.status.equals('active'),
                ))
                .get();
        final grants =
            await (_db.select(_db.rolePermissions)..where(
                  (p) =>
                      p.establishmentId.equals(_establishment) &
                      p.deletedAt.isNull() &
                      p.permissionCode.equals(Permissions.usersManage) &
                      p.roleId.equals(id).not(),
                ))
                .get();
        final activeRoles =
            await (_db.select(_db.roles)..where(
                  (r) =>
                      r.establishmentId.equals(_establishment) &
                      r.deletedAt.isNull(),
                ))
                .get();
        if (!active.any(
          (a) => links.any(
            (l) =>
                l.accountId == a.id &&
                grants.any(
                  (g) =>
                      g.roleId == l.roleId &&
                      activeRoles.any((r) => r.id == g.roleId),
                ),
          ),
        )) {
          throw const SettingsActionException(
            'Conservez au moins un gestionnaire actif.',
          );
        }
      }
      for (final p in existing) {
        if (p.deletedAt == null &&
            !role.permissions.contains(p.permissionCode)) {
          await _writer.delete('role_permissions', p.id);
        }
      }
      for (final code in role.permissions) {
        final previous = existing
            .where((p) => p.permissionCode == code)
            .firstOrNull;
        if (previous != null && previous.deletedAt != null) {
          await _writer.restore('role_permissions', previous.id);
        } else if (previous == null) {
          await _writer.insert('role_permissions', {
            'role_id': id,
            'permission_code': code,
          });
        }
      }
    });
    // Les droits du compte courant prennent effet immédiatement.
    _current.value = await AccountDirectory(
      _manager,
    ).loadAccount(_current.value.accountId);
    _context.notify(ClinicalChange.access);
    _context.notify(ClinicalChange.data);
  }

  Future<void> setTextSize(int size) async {
    await (_db.update(_db.localSession)..where((s) => s.slot.equals(0))).write(
      LocalSessionCompanion(textSize: Value(size)),
    );
    _context.notify(ClinicalChange.data);
  }

  Future<void> saveShiftHours(int day, int night) async {
    await _writer.transaction(() async {
      for (final entry in {
        'care.day_shift_start_hour': day,
        'care.night_shift_start_hour': night,
      }.entries) {
        final row =
            await (_db.select(_db.establishmentSettings)..where(
                  (s) =>
                      s.establishmentId.equals(_establishment) &
                      s.key.equals(entry.key),
                ))
                .getSingleOrNull();
        if (row == null) {
          await _writer.insert('establishment_settings', {
            'key': entry.key,
            'value_json': jsonEncode(entry.value),
          });
        } else {
          if (row.deletedAt != null) {
            await _writer.restore('establishment_settings', row.id);
          }
          await _writer.update('establishment_settings', row.id, {
            'value_json': jsonEncode(entry.value),
          });
        }
      }
    });
    _context.notify(ClinicalChange.data);
  }
}
