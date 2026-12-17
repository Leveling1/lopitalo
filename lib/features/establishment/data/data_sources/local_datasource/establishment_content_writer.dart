import 'dart:convert';

import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/surveillance_profile_store.dart';
import 'package:lopitalo/features/establishment/data/templates/general_hospital_template.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';

/// Écrit l'organisation, les rôles et les catalogues d'un établissement.
///
/// Une ligne déjà présente (copie du serveur) est **complétée**, jamais
/// recréée : les identifiants restent ceux du serveur.
class EstablishmentContentWriter {
  EstablishmentContentWriter(this._db, this._writer);

  final AppDatabase _db;
  final LocalWriter _writer;

  Future<void> write(EstablishmentSetup setup, {required String ownerId}) =>
      _writer.transaction(() async {
        final labUnitId = await _writeOrganization(setup);
        final adminRoleId = await _writeRoles(setup);
        await _put('account_roles', {
          'account_id': ownerId,
          'role_id': adminRoleId,
        }, const {});
        await _writeClinicalCatalogs(setup, labUnitId);
      });

  /// Lignes actives par table, lues une seule fois.
  final _rows = <String, List<Map<String, Object?>>>{};

  Future<List<Map<String, Object?>>> _read(String table) async =>
      _rows[table] ??= [
        for (final row
            in await _db
                .customSelect('SELECT * FROM "$table" WHERE deleted_at IS NULL')
                .get())
          Map.of(row.data),
      ];

  /// Cherche la ligne par [key] ; la complète avec [values], ou la crée.
  Future<String> _put(
    String table,
    Map<String, Object?> key,
    Map<String, Object?> values,
  ) async {
    final rows = await _read(table);
    for (final row in rows) {
      if (!key.entries.every((e) => _same(row[e.key], e.value))) continue;
      final changes = {
        for (final e in values.entries)
          if (!_same(row[e.key], e.value)) e.key: e.value,
      };
      final id = row['id']! as String;
      await _writer.update(table, id, changes);
      return id;
    }
    final id = await _writer.insert(table, {...key, ...values});
    rows.add({'id': id, ...key, ...values});
    return id;
  }

  static bool _same(Object? stored, Object? value) =>
      _plain(stored) == _plain(value);

  static Object? _plain(Object? value) => switch (value) {
    final bool b => b ? 1 : 0,
    final String s => s.trim().toLowerCase(),
    _ => value,
  };

  /// Services, salles et lits. Renvoie le premier plateau technique (labo).
  Future<String?> _writeOrganization(EstablishmentSetup setup) async {
    String? technical;
    for (var i = 0; i < setup.services.length; i++) {
      final service = setup.services[i];
      final unitId = await _put(
        'units',
        {'name': service.name.trim()},
        {
          'kind': service.technical ? 'technical' : 'care',
          'short_name': _blank(service.shortName) ?? service.name.trim(),
          'sort_order': i,
        },
      );
      if (service.technical) {
        technical ??= unitId;
      } else {
        final unit = await (_db.select(
          _db.units,
        )..where((u) => u.id.equals(unitId))).getSingle();
        await SurveillanceProfileStore(_db, _writer).forUnit(unit);
      }
      for (var r = 0; r < service.rooms.length; r++) {
        final room = service.rooms[r];
        final roomId = await _put(
          'rooms',
          {'unit_id': unitId, 'name': room.name.trim()},
          {'prefix': _blank(room.prefix), 'sort_order': r},
        );
        for (var b = 0; b < room.beds.length; b++) {
          await _put(
            'beds',
            {'room_id': roomId, 'label': room.beds[b]},
            {'sort_order': b},
          );
        }
      }
    }
    return technical;
  }

  /// Rôles et leurs permissions. Renvoie le rôle système (administrateur).
  Future<String> _writeRoles(EstablishmentSetup setup) async {
    String? admin;
    for (var i = 0; i < setup.roles.length; i++) {
      final role = setup.roles[i];
      final roleId = await _put(
        'roles',
        {'name': role.name.trim()},
        {'scope': role.scope, 'is_system': role.isSystem, 'sort_order': i},
      );
      if (role.isSystem) admin ??= roleId;
      // Le serveur attribue d'abord des droits simplifiés : seuls ceux de
      // l'assistant doivent rester.
      for (final row in [...await _read('role_permissions')]) {
        if (row['role_id'] != roleId ||
            role.permissions.contains(row['permission_code'])) {
          continue;
        }
        await _writer.delete('role_permissions', row['id']! as String);
        _rows['role_permissions']!.remove(row);
      }
      for (final code in role.permissions) {
        await _put('role_permissions', {
          'role_id': roleId,
          'permission_code': code,
        }, const {});
      }
    }
    return admin!;
  }

  Future<void> _writeClinicalCatalogs(
    EstablishmentSetup setup,
    String? labUnitId,
  ) async {
    for (var i = 0; i < setup.priorities.length; i++) {
      final level = setup.priorities[i];
      await _put(
        'priority_levels',
        {'name': level.name},
        {
          'tone': level.tone.name,
          'sort_order': i,
          'default_unseen_delay_min': level.unseenDelayMin,
          'is_default': i == 0,
        },
      );
    }
    for (var i = 0; i < ClinicalDefaults.admissionStatuses.length; i++) {
      final (label, base) = ClinicalDefaults.admissionStatuses[i];
      await _put(
        'admission_statuses',
        {'label': label},
        {'base_state': base, 'sort_order': i},
      );
    }
    for (var i = 0; i < ClinicalDefaults.visitTypes.length; i++) {
      await _put(
        'visit_types',
        {'name': ClinicalDefaults.visitTypes[i]},
        {'sort_order': i},
      );
    }
    final vitalIds = <String, String>{};
    for (var i = 0; i < ClinicalDefaults.vitals.length; i++) {
      final (code, name, short, unit, type, decimals, low, high, chart) =
          ClinicalDefaults.vitals[i];
      final id = await _put(
        'vital_parameters',
        {'code': code},
        {
          'name': name,
          'short_name': short,
          'unit': unit,
          'value_type': type,
          'decimals': decimals,
          'show_chart': chart,
          'sort_order': i,
        },
      );
      vitalIds[code] = id;
      if (low != null || high != null) {
        await _put(
          'vital_normal_ranges',
          {'parameter_id': id},
          {'normal_low': low, 'normal_high': high},
        );
      }
    }
    for (var i = 0; i < ClinicalDefaults.exams.length; i++) {
      final (name, code, kind, parameters) = ClinicalDefaults.exams[i];
      final examId = await _put(
        'exam_types',
        {'code': code},
        {
          'name': name,
          'performing_unit_id': labUnitId,
          'result_kind': kind,
          'urgent_reminder_min': setup.labReminderMin,
          'sort_order': i,
        },
      );
      for (var k = 0; k < parameters.length; k++) {
        final (label, unit, low, high) = parameters[k];
        await _put(
          'exam_parameters',
          {'exam_type_id': examId, 'name': label},
          {
            'unit': unit,
            'value_type': low == null && unit == null ? 'text' : 'number',
            'normal_low': low,
            'normal_high': high,
            'vital_parameter_id': code == 'GLY' ? vitalIds['glucose'] : null,
            'sort_order': k,
          },
        );
      }
    }
    for (final (type, delay, repeat, recipient)
        in ClinicalDefaults.alertRules) {
      await _put(
        'alert_rules',
        {'alert_type': type},
        {
          'delay_min': delay,
          'repeat_min': type == 'urgent_exam' ? setup.labReminderMin : repeat,
          'recipient_kind': recipient,
        },
      );
    }
    for (final entry in {
      ...ClinicalDefaults.careSettings,
      ...ClinicalDefaults.securitySettings,
    }.entries) {
      await _put(
        'establishment_settings',
        {'key': entry.key},
        {'value_json': jsonEncode(entry.value)},
      );
    }
    for (final module in ClinicalDefaults.modules) {
      await _put(
        'establishment_modules',
        {'module_code': module},
        {'enabled': true},
      );
    }
  }

  static String? _blank(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
