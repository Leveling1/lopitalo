import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/permissions.dart' as access;
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/sync/hlc.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';

/// Refus par défaut : une table nouvelle doit recevoir une politique explicite.
class OperationVerifier {
  OperationVerifier(this.db, this.establishmentId, {DateTime Function()? now})
    : now = now ?? DateTime.now;
  final AppDatabase db;
  final String establishmentId;
  final DateTime Function() now;

  static const permissions = <String, String>{
    'establishments': access.Permissions.settingsManage,
    'establishment_settings': access.Permissions.settingsManage,
    'establishment_modules': access.Permissions.settingsManage,
    'units': access.Permissions.organizationManage,
    'rooms': access.Permissions.organizationManage,
    'beds': access.Permissions.organizationManage,
    'accounts': access.Permissions.usersManage,
    'roles': access.Permissions.usersManage,
    'role_permissions': access.Permissions.usersManage,
    'account_roles': access.Permissions.usersManage,
    'account_units': access.Permissions.usersManage,
    'devices': access.Permissions.devicesManage,
    'priority_levels': access.Permissions.settingsManage,
    'admission_statuses': access.Permissions.settingsManage,
    'visit_types': access.Permissions.settingsManage,
    'vital_parameters': access.Permissions.settingsManage,
    'vital_normal_ranges': access.Permissions.settingsManage,
    'exam_types': access.Permissions.settingsManage,
    'exam_parameters': access.Permissions.settingsManage,
    'alert_rules': access.Permissions.alarmsManage,
    'custom_fields': access.Permissions.settingsManage,
    'patients': access.Permissions.patientAdmit,
    'visits': access.Permissions.patientAdmit,
    'admissions': access.Permissions.patientAdmit,
    'bed_assignments': access.Permissions.patientAdmit,
    'diagnoses': access.Permissions.patientAdmit,
    'medical_history': access.Permissions.patientAdmit,
    'allergies': access.Permissions.patientAdmit,
    'vital_readings': access.Permissions.vitalsWrite,
    'vital_values': access.Permissions.vitalsWrite,
    'care_plans': access.Permissions.careWrite,
    'clinical_notes': access.Permissions.notesWrite,
    'custom_field_values': access.Permissions.careWrite,
    'exam_requests': access.Permissions.labRequest,
    'exam_request_events': access.Permissions.labResultWrite,
    'exam_results': access.Permissions.labResultWrite,
    'exam_result_values': access.Permissions.labResultWrite,
    'reminders': access.Permissions.alarmsManage,
    'record_access_logs': access.Permissions.patientRead,
  };

  Future<DeviceRow> device(String id, {bool allowRevoked = false}) async {
    final device = await (db.select(
      db.devices,
    )..where((d) => d.id.equals(id))).getSingleOrNull();
    if (device == null ||
        device.establishmentId != establishmentId ||
        (!allowRevoked &&
            (device.revokedAt != null || device.deletedAt != null))) {
      throw StateError('Appareil inconnu ou révoqué.');
    }
    final account = await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(device.accountId ?? ''))).getSingleOrNull();
    if (account == null ||
        account.establishmentId != establishmentId ||
        (!allowRevoked &&
            (account.status == 'disabled' || account.deletedAt != null))) {
      throw StateError('Compte de l’appareil inactif.');
    }
    return device;
  }

  Future<void> verify(SyncOperation op, {bool trustedServer = false}) async {
    if (op.establishmentId != establishmentId ||
        op.schemaVersion < 1 ||
        op.schemaVersion > AppDatabase.currentSchemaVersion ||
        !permissions.containsKey(op.table) ||
        op.id.isEmpty ||
        op.rowId.isEmpty ||
        op.changes.isEmpty ||
        !{'insert', 'update', 'delete'}.contains(op.action)) {
      throw StateError('Opération incompatible.');
    }
    final hlc = Hlc.parse(op.hlc);
    if (hlc.node != op.deviceId ||
        hlc.millis < 0 ||
        hlc.counter < 0 ||
        hlc.counter > 0xffff ||
        hlc.toString() != op.hlc ||
        hlc.millis >
            now().millisecondsSinceEpoch + HlcClock.maxDrift.inMilliseconds) {
      throw StateError('Horodatage invalide.');
    }
    final origin = trustedServer
        ? await (db.select(db.devices)..where(
                (d) =>
                    d.id.equals(op.deviceId) &
                    d.establishmentId.equals(establishmentId),
              ))
              .getSingle()
        : await device(op.deviceId);
    if (origin.accountId == null || origin.accountId != op.accountId) {
      throw StateError('Auteur différent du compte lié à l’appareil.');
    }
    if (!await DeviceKeys.verify(
      op.bytesToSign,
      signatureB64: op.signature,
      publicKeyB64: origin.publicKey,
    )) {
      throw StateError('Signature de modification invalide.');
    }
    final info = db.allTables.firstWhere((t) => t.actualTableName == op.table);
    final columns = info.$columns.map((c) => c.$name).toSet();
    final forbidden = {'id', 'updated_at', 'updated_by'};
    if (op.table != 'record_access_logs') {
      forbidden.addAll({'establishment_id', 'device_id'});
    }
    if (op.action != 'insert') forbidden.addAll({'created_at', 'created_by'});
    if (op.changes.keys.any(
          (c) => !columns.contains(c) || forbidden.contains(c),
        ) ||
        (op.changes.containsKey('establishment_id') &&
            op.changes['establishment_id'] != establishmentId) ||
        (op.table == 'record_access_logs' &&
            (op.changes['device_id'] != op.deviceId ||
                op.changes['account_id'] != op.accountId)) ||
        (op.action == 'delete' &&
            (op.changes.length != 1 || op.changes['deleted_at'] == null)) ||
        (op.action == 'insert' && op.changes.containsKey('deleted_at')) ||
        (op.changes.containsKey('created_by') &&
            op.changes['created_by'] != op.accountId)) {
      throw StateError('Colonnes de modification interdites.');
    }
    if ((AppDatabase.appendOnlyTables.contains(op.table) ||
            op.table == 'record_access_logs') &&
        op.action != 'insert') {
      throw StateError('Table en ajout seul.');
    }
    if (trustedServer) return;
    final directory = AccountDirectoryAdapter(db);
    var permission = permissions[op.table]!;
    if (op.table == 'exam_request_events' &&
        op.changes['event'] == 'requested') {
      permission = access.Permissions.labRequest;
    }
    if (op.table == 'exam_requests' &&
        op.action == 'update' &&
        op.changes.length == 1 &&
        {'received', 'result_entered'}.contains(op.changes['current_status'])) {
      permission = access.Permissions.labResultWrite;
    }
    // Examen demandé en toutes lettres : il crée son type, sans paramètres. Le
    // droit de demander un examen suffit ; le catalogue réglé par
    // l'établissement (codes, normes) reste réservé à l'administration.
    final freeExam = isFreeExam(op);
    if (freeExam) permission = access.Permissions.labRequest;
    await directory.authorize(op, permission, shared: freeExam);
  }

  static bool isFreeExam(SyncOperation op) =>
      op.table == 'exam_types' &&
      op.action == 'insert' &&
      op.changes['result_kind'] == 'text' &&
      op.changes['name'] is String &&
      op.changes.keys.every(
        {'name', 'result_kind', 'created_at', 'created_by'}.contains,
      );
}

/// Lecture des droits sur la transaction de réception, jamais ceux du relayeur.
class AccountDirectoryAdapter {
  AccountDirectoryAdapter(this.db);
  final AppDatabase db;

  /// [shared] : ligne commune à l'établissement, sans service à vérifier.
  Future<void> authorize(
    SyncOperation op,
    String permission, {
    bool shared = false,
  }) async {
    final account = await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(op.accountId ?? ''))).getSingleOrNull();
    final selfActivation =
        account != null &&
        op.table == 'accounts' &&
        op.rowId == account.id &&
        op.action == 'update' &&
        account.status == 'pending' &&
        op.changes['status'] == 'active' &&
        op.changes['password_hash'] is String &&
        op.changes.keys.every(
          {
            'password_hash',
            'status',
            'activated_at',
            'activation_code_hash',
            'activation_expires_at',
            'activation_attempts',
          }.contains,
        ) &&
        op.changes['activation_code_hash'] == null &&
        op.changes['activation_expires_at'] == null;
    if (account == null ||
        account.establishmentId != op.establishmentId ||
        (account.status != 'active' && !selfActivation) ||
        account.deletedAt != null) {
      throw StateError('Auteur inactif.');
    }
    if (selfActivation) return;
    final grants = await db
        .customSelect(
          'SELECT r.scope FROM account_roles ar JOIN roles r ON r.id=ar.role_id '
          'AND r.establishment_id=ar.establishment_id JOIN role_permissions rp ON rp.role_id=r.id '
          'AND rp.establishment_id=r.establishment_id WHERE ar.account_id=? AND ar.establishment_id=? '
          'AND ar.deleted_at IS NULL AND r.deleted_at IS NULL AND rp.deleted_at IS NULL AND rp.permission_code=?',
          variables: [
            Variable(account.id),
            Variable(op.establishmentId),
            Variable(permission),
          ],
        )
        .get();
    if (!account.isOwner && grants.isEmpty) {
      throw StateError('Permission de l’auteur insuffisante.');
    }
    // Les clés et l’identité d’un appareil existant ne se remplacent jamais.
    if (op.table == 'devices' &&
        op.action != 'insert' &&
        op.changes.keys.any(
          {'public_key', 'account_id', 'enrolled_by', 'enrolled_at'}.contains,
        )) {
      throw StateError('Identité d’appareil immuable.');
    }
    if (op.table == 'accounts' &&
        (op.changes.containsKey('is_owner') || account.id == op.rowId) &&
        !account.isOwner) {
      throw StateError('Compte protégé.');
    }
    if (op.table == 'accounts') {
      final target = await (db.select(
        db.accounts,
      )..where((a) => a.id.equals(op.rowId))).getSingleOrNull();
      if (target?.isOwner == true &&
          (op.action == 'delete' ||
              op.changes['status'] == 'disabled' ||
              op.changes['is_owner'] == 0 ||
              op.changes['is_owner'] == false)) {
        throw StateError('Le propriétaire ne peut pas être désactivé.');
      }
    }
    if (shared ||
        account.isOwner ||
        grants.any((g) => g.data['scope'] == 'establishment')) {
      return;
    }
    // Sans preuve locale du périmètre, la réception échoue sans avancer le vecteur.
    final units =
        await (db.select(db.accountUnits)..where(
              (u) =>
                  u.accountId.equals(account.id) &
                  u.establishmentId.equals(op.establishmentId) &
                  u.deletedAt.isNull(),
            ))
            .get();
    final allowed = units.map((u) => u.unitId).toSet();
    final row = await db
        .customSelect(
          'SELECT * FROM "${op.table}" WHERE id=? AND establishment_id=?',
          variables: [Variable(op.rowId), Variable(op.establishmentId)],
        )
        .getSingleOrNull();
    final values = <String, Object?>{...?row?.data, ...op.changes};
    if (_openToAnyLab(op.table, values, permission) ||
        await _covered(values, op, permission, allowed)) {
      return;
    }
    throw StateError('Périmètre de l’auteur non vérifiable.');
  }

  /// Une demande sans service désigné est vue par tous les laboratoires :
  /// toute personne autorisée à saisir un résultat peut y répondre.
  static bool _openToAnyLab(
    String table,
    Map<String, Object?> row,
    String permission,
  ) =>
      table == 'exam_requests' &&
      permission == access.Permissions.labResultWrite &&
      row['performing_unit_id'] == null;

  Future<bool> _covered(
    Map<String, Object?> values,
    SyncOperation op,
    String permission,
    Set<String> allowed, {
    int depth = 0,
  }) async {
    if (depth > 4) return false;
    final unit =
        values['unit_id'] ??
        (permission == access.Permissions.labResultWrite
            ? values['performing_unit_id']
            : values['requesting_unit_id']);
    if (unit != null) return allowed.contains(unit);
    const parents = {
      'reading_id': 'vital_readings',
      'result_id': 'exam_results',
      'request_id': 'exam_requests',
      'admission_id': 'admissions',
      'visit_id': 'visits',
      'room_id': 'rooms',
    };
    for (final parent in parents.entries) {
      final id = values[parent.key];
      if (id == null) continue;
      final row = await db
          .customSelect(
            'SELECT * FROM "${parent.value}" WHERE id=? AND establishment_id=?',
            variables: [Variable(id), Variable(op.establishmentId)],
          )
          .getSingleOrNull();
      if (row != null &&
          (_openToAnyLab(parent.value, row.data, permission) ||
              await _covered(
                row.data,
                op,
                permission,
                allowed,
                depth: depth + 1,
              ))) {
        return true;
      }
    }
    final patient =
        values['patient_id'] ?? (op.table == 'patients' ? op.rowId : null);
    if (patient != null) {
      final visits =
          await (db.select(db.visits)..where(
                (v) =>
                    v.patientId.equals(patient as String) &
                    v.establishmentId.equals(op.establishmentId) &
                    v.deletedAt.isNull(),
              ))
              .get();
      final admissions =
          await (db.select(db.admissions)..where(
                (v) =>
                    v.patientId.equals(patient as String) &
                    v.establishmentId.equals(op.establishmentId) &
                    v.deletedAt.isNull(),
              ))
              .get();
      return visits.any((v) => allowed.contains(v.unitId)) ||
          admissions.any((v) => allowed.contains(v.unitId));
    }
    return false;
  }
}
