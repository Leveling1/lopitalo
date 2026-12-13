import 'package:lopitalo/core/database/services/surveillance_profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/registration_codec.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../../domain/entities/registration_draft_builder.dart';
import '../../../domain/entities/registration_location.dart';
import 'dart:convert';

import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/identifiers.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/core/security/secure_random.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/establishment/data/templates/general_hospital_template.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_template.dart';

/// Base locale de la feature « Inscription d'un établissement ».
///
/// Installe sur ce premier appareil l’établissement, son organisation, ses
/// catalogues et le propriétaire, après confirmation de l’inscription en ligne.
class EstablishmentLocalDataSource {
  EstablishmentLocalDataSource({
    required DatabaseManager manager,
    required DeviceKeys keys,
    required LocalWriter writer,
    required LocalSessionStore sessions,
    required AccountDirectory accounts,
    required CurrentAccountHolder current,
    required PasswordHasher hasher,
    required String platform,
    DateTime Function()? now,
  }) : _manager = manager,
       _keys = keys,
       _writer = writer,
       _sessions = sessions,
       _accounts = accounts,
       _current = current,
       _hasher = hasher,
       _platform = platform,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final DeviceKeys _keys;
  final LocalWriter _writer;
  final LocalSessionStore _sessions;
  final AccountDirectory _accounts;
  final CurrentAccountHolder _current;
  final PasswordHasher _hasher;
  final String _platform;
  final DateTime Function() _now;

  static const _draftKey = 'establishment_registration_v1';
  SharedPreferencesAsync get _preferences => SharedPreferencesAsync();

  Future<RegistrationDraft> readRegistrationDraft() async {
    final raw = await _preferences.getString(_draftKey);
    if (raw != null)
      return RegistrationCodec.decode(jsonDecode(raw) as Map<String, dynamic>);
    final template = await readTemplate();
    return RegistrationDraftBuilder.build(
      setup: template.initial.copyWith(
        country: RegistrationLocation.defaultCountry,
        city: RegistrationLocation.defaultCity,
        timezone: RegistrationLocation.defaultTimezone,
      ),
      template: template,
      newService: '',
      selectedService: 0,
    );
  }

  Future<void> save(RegistrationDraft draft) => _preferences.setString(
    _draftKey,
    jsonEncode(RegistrationCodec.encode(draft)),
  );

  Future<RegistrationTemplate> readTemplate() async =>
      GeneralHospitalTemplate.template;

  Future<(RegistrationResult, Session)> register(
    EstablishmentSetup setup,
  ) async {
    // Un appareil, un établissement : jamais d'écrasement d'un établissement
    // déjà rattaché. Une base sans session (inscription interrompue) est
    // effacée.
    if (await _manager.exists()) {
      await _manager.open();
      if (await _sessions.read() != null) {
        throw const AlreadyEnrolledException();
      }
      await _manager.destroy();
    }
    await _keys.destroy();
    final db = await _manager.open();
    _writer.reset();

    final establishmentId = LocalWriter.newId();
    final deviceId = LocalWriter.newId();
    final ownerId = LocalWriter.newId();
    final context = DeviceContext(
      establishmentId: establishmentId,
      deviceId: deviceId,
      deviceCode: SecureRandom.readableCode(2),
      accountId: ownerId,
    );
    await _sessions.attach(context);
    final publicKey = await _keys.create();
    final code = Identifiers.establishmentCode(
      setup.name,
      SecureRandom.readableCode(2),
    );
    final username = setup.owner.email.trim().toLowerCase();
    final passwordHash = await _hasher.hash(setup.owner.password);
    final now = _now().toUtc();

    await _writer.transaction(() async {
      await _seedPermissions(db);
      await _writer.insert('establishments', {
        'code': code,
        'name': setup.name.trim(),
        'type': setup.type,
        'country': _blank(setup.country),
        'city': _blank(setup.city),
        'timezone': setup.timezone,
        'template_id': GeneralHospitalTemplate.code,
        'owner_account_id': ownerId,
      }, id: establishmentId);
      await _writer.insert('devices', {
        'account_id': ownerId,
        'platform': _platform,
        'public_key': publicKey,
        'enrolled_at': now,
        'enrolled_by': ownerId,
      }, id: deviceId);
      final technicalUnitId = await _writeOrganization(setup);
      final adminRoleId = await _writeRoles(setup);
      await _writer.insert('accounts', {
        'username': username,
        'last_name': setup.owner.lastName.trim(),
        'first_name': setup.owner.firstName.trim(),
        'job_title': _blank(setup.owner.jobTitle),
        'email': setup.owner.email.trim().toLowerCase(),
        'is_owner': true,
        'password_hash': passwordHash,
        'status': 'active',
        'activated_at': now,
      }, id: ownerId);
      await _writer.insert('account_roles', {
        'account_id': ownerId,
        'role_id': adminRoleId,
      });
      await _writeClinicalCatalogs(setup, technicalUnitId);
    });

    await _sessions.recordFullLogin(ownerId, now);
    final lockMin =
        ClinicalDefaults.securitySettings['security.lock_after_min']! as int;
    await _sessions.setAccount(
      ownerId,
      unlockedUntil: now.add(Duration(minutes: lockMin)),
    );
    _current.value = await _accounts.loadAccount(ownerId);
    final session = await _accounts.buildSession(ownerId);
    return (
      RegistrationResult(establishmentCode: code, ownerUsername: username),
      session,
    );
  }

  Future<void> _seedPermissions(AppDatabase db) async {
    await db.batch((b) {
      b.insertAllOnConflictUpdate(db.permissions, [
        for (final p in Permissions.catalog)
          PermissionsCompanion.insert(
            code: p.code,
            module: p.module,
            label: p.label,
          ),
      ]);
    });
  }

  /// Services, salles et lits. Renvoie le premier plateau technique (labo).
  Future<String?> _writeOrganization(EstablishmentSetup setup) async {
    String? technical;
    for (var i = 0; i < setup.services.length; i++) {
      final service = setup.services[i];
      final unitId = await _writer.insert('units', {
        'kind': service.technical ? 'technical' : 'care',
        'name': service.name.trim(),
        'short_name': _blank(service.shortName) ?? service.name.trim(),
        'sort_order': i,
      });
      if (!service.technical) {
        final unit = await (_manager.db.select(
          _manager.db.units,
        )..where((u) => u.id.equals(unitId))).getSingle();
        await SurveillanceProfileStore(_manager.db, _writer).forUnit(unit);
      }
      if (service.technical) technical ??= unitId;
      for (var r = 0; r < service.rooms.length; r++) {
        final room = service.rooms[r];
        final roomId = await _writer.insert('rooms', {
          'unit_id': unitId,
          'name': room.name.trim(),
          'prefix': _blank(room.prefix),
          'sort_order': r,
        });
        for (var b = 0; b < room.beds.length; b++) {
          await _writer.insert('beds', {
            'room_id': roomId,
            'label': room.beds[b],
            'sort_order': b,
          });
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
      final roleId = await _writer.insert('roles', {
        'name': role.name.trim(),
        'scope': role.scope,
        'is_system': role.isSystem,
        'sort_order': i,
      });
      if (role.isSystem) admin ??= roleId;
      for (final code in role.permissions) {
        await _writer.insert('role_permissions', {
          'role_id': roleId,
          'permission_code': code,
        });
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
      await _writer.insert('priority_levels', {
        'name': level.name,
        'tone': level.tone.name,
        'sort_order': i,
        'default_unseen_delay_min': level.unseenDelayMin,
        'is_default': i == 0,
      });
    }
    for (var i = 0; i < ClinicalDefaults.admissionStatuses.length; i++) {
      final (label, base) = ClinicalDefaults.admissionStatuses[i];
      await _writer.insert('admission_statuses', {
        'label': label,
        'base_state': base,
        'sort_order': i,
      });
    }
    for (var i = 0; i < ClinicalDefaults.visitTypes.length; i++) {
      await _writer.insert('visit_types', {
        'name': ClinicalDefaults.visitTypes[i],
        'sort_order': i,
      });
    }
    final vitalIds = <String, String>{};
    for (var i = 0; i < ClinicalDefaults.vitals.length; i++) {
      final (code, name, short, unit, type, decimals, low, high, chart) =
          ClinicalDefaults.vitals[i];
      final id = await _writer.insert('vital_parameters', {
        'code': code,
        'name': name,
        'short_name': short,
        'unit': unit,
        'value_type': type,
        'decimals': decimals,
        'show_chart': chart,
        'sort_order': i,
      });
      vitalIds[code] = id;
      if (low != null || high != null) {
        await _writer.insert('vital_normal_ranges', {
          'parameter_id': id,
          'normal_low': low,
          'normal_high': high,
        });
      }
    }
    for (var i = 0; i < ClinicalDefaults.exams.length; i++) {
      final (name, code, kind, parameters) = ClinicalDefaults.exams[i];
      final examId = await _writer.insert('exam_types', {
        'name': name,
        'code': code,
        'performing_unit_id': labUnitId,
        'result_kind': kind,
        'urgent_reminder_min': setup.labReminderMin,
        'sort_order': i,
      });
      for (var k = 0; k < parameters.length; k++) {
        final (label, unit, low, high) = parameters[k];
        await _writer.insert('exam_parameters', {
          'exam_type_id': examId,
          'name': label,
          'unit': unit,
          'value_type': low == null && unit == null ? 'text' : 'number',
          'normal_low': low,
          'normal_high': high,
          'vital_parameter_id': code == 'GLY' ? vitalIds['glucose'] : null,
          'sort_order': k,
        });
      }
    }
    for (final (type, delay, repeat, recipient)
        in ClinicalDefaults.alertRules) {
      await _writer.insert('alert_rules', {
        'alert_type': type,
        'delay_min': delay,
        'repeat_min': type == 'urgent_exam' ? setup.labReminderMin : repeat,
        'recipient_kind': recipient,
      });
    }
    for (final entry in {
      ...ClinicalDefaults.careSettings,
      ...ClinicalDefaults.securitySettings,
    }.entries) {
      await _writer.insert('establishment_settings', {
        'key': entry.key,
        'value_json': jsonEncode(entry.value),
      });
    }
    for (final module in ClinicalDefaults.modules) {
      await _writer.insert('establishment_modules', {
        'module_code': module,
        'enabled': true,
      });
    }
  }

  static String? _blank(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// Cet appareil est déjà rattaché à un établissement.
class AlreadyEnrolledException implements Exception {
  const AlreadyEnrolledException();
}
