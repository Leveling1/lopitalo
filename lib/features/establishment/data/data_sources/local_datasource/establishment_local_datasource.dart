import 'package:lopitalo/core/database/services/owner_copy_installer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/registration_codec.dart';
import '../../../domain/entities/registration_draft.dart';
import '../../../domain/entities/registration_draft_builder.dart';
import '../../../domain/entities/registration_location.dart';
import 'establishment_content_writer.dart';
import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators;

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
    OwnerCopyInstaller? copies,
    DateTime Function()? now,
  }) : _manager = manager,
       _keys = keys,
       _writer = writer,
       _sessions = sessions,
       _accounts = accounts,
       _current = current,
       _hasher = hasher,
       _platform = platform,
       _copies = copies,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final DeviceKeys _keys;
  final LocalWriter _writer;
  final LocalSessionStore _sessions;
  final AccountDirectory _accounts;
  final CurrentAccountHolder _current;
  final PasswordHasher _hasher;
  final String _platform;
  final OwnerCopyInstaller? _copies;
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

  /// [serverCopy] : l'établissement tel que le serveur vient de le créer. Il
  /// est installé avec ses identifiants, puis complété ; les compléments
  /// partent à la première synchronisation.
  Future<(RegistrationResult, Session)> register(
    EstablishmentSetup setup, {
    Map<String, dynamic>? serverCopy,
  }) async {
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

    final ids = serverCopy == null ? null : _copies?.identify(serverCopy);
    final establishmentId = ids?.establishmentId ?? LocalWriter.newId();
    final ownerId = ids?.accountId ?? LocalWriter.newId();
    final context = DeviceContext(
      establishmentId: establishmentId,
      deviceId: LocalWriter.newId(),
      deviceCode: SecureRandom.readableCode(2),
      accountId: ownerId,
    );
    final publicKey = await _keys.create();
    final passwordHash = await _hasher.hash(setup.owner.password);
    final now = _now().toUtc();

    await _writer.transaction(() async {
      await _sessions.attach(context);
      if (ids == null) {
        await _createLocally(db, setup, establishmentId, ownerId, passwordHash);
      } else {
        await _copies!.install(
          serverCopy!,
          deviceId: context.deviceId,
          passwordHash: passwordHash,
        );
      }
      await _writer.insert('devices', {
        'account_id': ownerId,
        'platform': _platform,
        'public_key': publicKey,
        'enrolled_at': now,
        'enrolled_by': ownerId,
      }, id: context.deviceId);
      // Un propriétaire qui a déjà un rôle retrouve un établissement déjà
      // réglé : la saisie de l'assistant ne l'écrase pas.
      final roles =
          await (db.select(db.accountRoles)..where(
                (a) => a.accountId.equals(ownerId) & a.deletedAt.isNull(),
              ))
              .get();
      if (roles.isEmpty) {
        await EstablishmentContentWriter(
          db,
          _writer,
        ).write(setup, ownerId: ownerId);
      }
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
    final establishment = await db.select(db.establishments).getSingle();
    return (
      RegistrationResult(
        establishmentCode: establishment.code,
        ownerUsername: setup.owner.email.trim().toLowerCase(),
      ),
      session,
    );
  }

  /// Sans serveur : l'établissement et son propriétaire naissent ici.
  Future<void> _createLocally(
    AppDatabase db,
    EstablishmentSetup setup,
    String establishmentId,
    String ownerId,
    String passwordHash,
  ) async {
    final email = setup.owner.email.trim().toLowerCase();
    await _seedPermissions(db);
    await _writer.insert('establishments', {
      'code': Identifiers.establishmentCode(
        setup.name,
        SecureRandom.readableCode(2),
      ),
      'name': setup.name.trim(),
      'type': setup.type,
      'country': _blank(setup.country),
      'city': _blank(setup.city),
      'timezone': setup.timezone,
      'template_id': GeneralHospitalTemplate.code,
      'owner_account_id': ownerId,
    }, id: establishmentId);
    await _writer.insert('accounts', {
      'username': email,
      'last_name': setup.owner.lastName.trim(),
      'first_name': setup.owner.firstName.trim(),
      'job_title': _blank(setup.owner.jobTitle),
      'email': email,
      'is_owner': true,
      'password_hash': passwordHash,
      'status': 'active',
      'activated_at': _now().toUtc(),
    }, id: ownerId);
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

  static String? _blank(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// Cet appareil est déjà rattaché à un établissement.
class AlreadyEnrolledException implements Exception {
  const AlreadyEnrolledException();
}
