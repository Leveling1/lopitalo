import 'package:drift/drift.dart';
import 'invitation_snapshot.dart';
import 'package:lopitalo/core/access/establishment_code.dart';
import 'package:lopitalo/core/access/identifiers.dart';
import 'package:lopitalo/core/access/login_name.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/security/activation_codes.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';

/// Le compte demandé n'existe pas ou ne peut pas changer ainsi.
class StaffActionException implements Exception {
  const StaffActionException(this.message);

  final String message;
}

/// Base locale de la feature « Personnel ».
class UsersLocalDataSource {
  UsersLocalDataSource({
    required DatabaseManager manager,
    required LocalWriter writer,
    required LocalSessionStore sessions,
    DateTime Function()? now,
  }) : _manager = manager,
       _writer = writer,
       _sessions = sessions,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final LocalWriter _writer;
  final LocalSessionStore _sessions;
  final DateTime Function() _now;

  AppDatabase get _db => _manager.db;

  static const _statusLabels = {
    'active': ('Actif', StatusTone.active),
    'pending': ('À activer', StatusTone.pending),
    'disabled': ('Suspendu', StatusTone.inactive),
  };

  Future<StaffData> readStaff(String? selectedId) async {
    final establishment = await _db.select(_db.establishments).getSingle();
    final accounts =
        await (_db.select(_db.accounts)
              ..where((a) => a.deletedAt.isNull())
              ..orderBy([
                (a) => OrderingTerm.asc(a.lastName),
                (a) => OrderingTerm.asc(a.firstName),
              ]))
            .get();
    final roles =
        await (_db.select(_db.roles)
              ..where((r) => r.deletedAt.isNull())
              ..orderBy([(r) => OrderingTerm.asc(r.sortOrder)]))
            .get();
    final units =
        await (_db.select(_db.units)
              ..where((u) => u.deletedAt.isNull() & u.archivedAt.isNull())
              ..orderBy([(u) => OrderingTerm.asc(u.sortOrder)]))
            .get();
    final accountRoles = await (_db.select(
      _db.accountRoles,
    )..where((r) => r.deletedAt.isNull())).get();
    final accountUnits = await (_db.select(
      _db.accountUnits,
    )..where((u) => u.deletedAt.isNull())).get();

    final roleName = {for (final r in roles) r.id: r.name};
    final unitName = {for (final u in units) u.id: u.name};
    String rolesOf(String id) => accountRoles
        .where((r) => r.accountId == id)
        .map((r) => roleName[r.roleId])
        .whereType<String>()
        .join(', ');
    String unitsOf(String id) {
      final names = accountUnits
          .where((u) => u.accountId == id)
          .map((u) => unitName[u.unitId])
          .whereType<String>()
          .toList();
      return names.isEmpty ? 'Tous' : names.join(', ');
    }

    final staff = [
      for (final a in accounts)
        _member(
          a,
          rolesOf(a.id),
          unitsOf(a.id),
          roleNames: accountRoles
              .where((r) => r.accountId == a.id)
              .map((r) => roleName[r.roleId])
              .whereType<String>()
              .toList(),
          serviceNames: accountUnits
              .where((u) => u.accountId == a.id)
              .map((u) => unitName[u.unitId])
              .whereType<String>()
              .toList(),
          roleIds: [
            for (final r in accountRoles)
              if (r.accountId == a.id && roleName.containsKey(r.roleId))
                r.roleId,
          ],
          unitIds: [
            for (final u in accountUnits)
              if (u.accountId == a.id && unitName.containsKey(u.unitId))
                u.unitId,
          ],
        ),
    ];
    final selected = staff.firstWhere(
      (m) => m.id == selectedId,
      orElse: () => staff.first,
    );
    final selectedRow = accounts.firstWhere((a) => a.id == selected.id);
    final pendingCount = staff.where((m) => m.isPending).length;
    final disabledCount = staff.where((m) => m.isDisabled).length;
    final careIndex = units.indexWhere((u) => u.kind == 'care');
    final defaultRole = roles.indexWhere((r) => !r.isSystem);

    return StaffData(
      establishment: establishment.name,
      accountCount: staff.length,
      filters: ['Tous · ${staff.length}', 'À activer · $pendingCount'],
      tabletFilters: ['Tous', 'À activer · $pendingCount'],
      desktopFilters: [
        'Tous · ${staff.length}',
        'À activer · $pendingCount',
        'Suspendus · $disabledCount',
      ],
      staff: staff,
      selected: selected,
      selectedStatus: await _statusLine(selectedRow),
      selectedFacts: [
        ('Rôle', selected.role.isEmpty ? '—' : selected.role),
        ('Services', selected.service),
        ('Identifiant de connexion', _loginIdentifier(selectedRow)),
        if (!selectedRow.isOwner)
          ("Code de l'établissement", EstablishmentCode.of(establishment.id)),
        ('Compte créé', await _createdLine(selectedRow)),
      ],
      activityTitle: "Activité aujourd'hui",
      activity: await _activity(selected.id),
      pendingTitle: _stateTitle(selectedRow),
      pendingDetail: await _stateDetail(selectedRow),
      pendingFacts: [
        ('Rôle', selected.role.isEmpty ? '—' : selected.role, false),
        ('Services', selected.service, false),
        ('Identifiant de connexion', _loginIdentifier(selectedRow), false),
        if (!selectedRow.isOwner)
          (
            "Code de l'établissement",
            EstablishmentCode.of(establishment.id),
            true,
          ),
        if (selectedRow.contactPhone != null)
          ('Téléphone', selectedRow.contactPhone!, true),
        ('Créé par', await _createdLine(selectedRow), false),
      ],
      roles: [for (final r in roles) r.name],
      roleIds: [for (final r in roles) r.id],
      role: defaultRole < 0 ? 0 : defaultRole,
      services: [for (final u in units) u.name],
      serviceIds: [for (final u in units) u.id],
      service: careIndex < 0 ? 0 : careIndex,
      rolesTable: [
        for (final r in roles)
          (
            r.name,
            accountRoles.where((x) => x.roleId == r.id).length,
            accountRoles
                .where((x) => x.roleId == r.id)
                .where(
                  (x) => accounts.any(
                    (a) => a.id == x.accountId && a.status == 'pending',
                  ),
                )
                .length,
          ),
      ],
    );
  }

  Future<Map<String, Object?>> invitationSnapshot(String accountId) =>
      InvitationSnapshot(_db).read(accountId);

  Future<IssuedCode> createAccount(NewStaff staff) async {
    final establishment = await _db.select(_db.establishments).getSingle();
    final username = await _freeUsername(
      establishment.code,
      staff.firstName,
      staff.lastName,
    );
    final code = ActivationCodes.generate();
    final expiresAt = await _expiry();
    final codeHash = await ActivationCodes.hash(code);
    late String accountId;
    await _writer.transaction(() async {
      accountId = await _writer.insert('accounts', {
        'username': username,
        'last_name': staff.lastName.trim(),
        if (staff.middleName.trim().isNotEmpty)
          'middle_name': staff.middleName.trim(),
        'first_name': staff.firstName.trim(),
        'contact_phone': staff.phone,
        'status': 'pending',
        'activation_code_hash': codeHash,
        'activation_expires_at': expiresAt,
        'activation_attempts': 0,
      });
      await _writer.insert('account_roles', {
        'account_id': accountId,
        'role_id': staff.roleId,
      });
      for (final unitId in staff.unitIds) {
        await _writer.insert('account_units', {
          'account_id': accountId,
          'unit_id': unitId,
        });
      }
    });
    return IssuedCode(
      accountId: accountId,
      name: LoginName.full(
        lastName: staff.lastName,
        middleName: staff.middleName,
        firstName: staff.firstName,
      ),
      firstName: staff.firstName.trim(),
      establishmentCode: EstablishmentCode.of(establishment.id),
      code: code,
      expiresAt: expiresAt,
      validity: _validity(expiresAt),
      validityDetail: "jusqu'au ${_date(expiresAt)} · usage unique",
    );
  }

  Future<IssuedCode> issueCode(String accountId) async {
    final account = await _account(accountId);
    if (account.isOwner) {
      throw const StaffActionException(
        "Le compte du propriétaire se récupère par e-mail, avec le serveur.",
      );
    }
    if (account.status == 'disabled') {
      throw const StaffActionException("Réactivez d'abord ce compte.");
    }
    final code = ActivationCodes.generate();
    final expiresAt = await _expiry();
    // Le compte repasse « à activer » : l'ancien mot de passe ne marche plus.
    await _writer.update('accounts', accountId, {
      'status': 'pending',
      'activated_at': null,
      'password_hash': null,
      'activation_code_hash': await ActivationCodes.hash(code),
      'activation_expires_at': expiresAt,
      'activation_attempts': 0,
    });
    return IssuedCode(
      accountId: accountId,
      name: _fullName(account),
      firstName: account.firstName,
      establishmentCode: EstablishmentCode.of(account.establishmentId),
      code: code,
      expiresAt: expiresAt,
      validity: _validity(expiresAt),
      validityDetail: "jusqu'au ${_date(expiresAt)} · usage unique",
    );
  }

  Future<void> setSuspended(String accountId, bool suspended) async {
    final account = await _account(accountId);
    if (account.isOwner) {
      throw const StaffActionException(
        'Le compte du propriétaire ne peut pas être suspendu.',
      );
    }
    // L'empreinte du mot de passe reste sur le téléphone de la personne : seule
    // la date d'activation dit ici si le compte a déjà servi.
    await _writer.update('accounts', accountId, {
      'status': suspended
          ? 'disabled'
          : (account.activatedAt == null ? 'pending' : 'active'),
      'disabled_at': suspended ? _now().toUtc() : null,
    });
  }

  /// Remplace le rôle et les services d'un compte. Les liens retirés sont
  /// supprimés logiquement ; un lien déjà connu est réactivé plutôt que
  /// recréé, pour garder l'unicité côté serveur.
  Future<void> updateAssignment(StaffAssignment assignment) async {
    final account = await _account(assignment.accountId);
    if (account.isOwner) {
      throw const StaffActionException(
        'Le rôle du propriétaire ne peut pas être modifié.',
      );
    }
    final role =
        await (_db.select(_db.roles)..where(
              (r) => r.id.equals(assignment.roleId) & r.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (role == null) throw const StaffActionException('Rôle introuvable.');
    final units =
        await (_db.select(_db.units)..where(
              (u) =>
                  u.id.isIn(assignment.unitIds) &
                  u.deletedAt.isNull() &
                  u.archivedAt.isNull(),
            ))
            .get();
    if (units.length != assignment.unitIds.length) {
      throw const StaffActionException('Un des services est introuvable.');
    }
    await _writer.transaction(() async {
      final roles = await (_db.select(
        _db.accountRoles,
      )..where((r) => r.accountId.equals(account.id))).get();
      await _sync(
        table: 'account_roles',
        links: [for (final r in roles) (r.id, r.roleId, r.deletedAt == null)],
        wanted: {assignment.roleId},
        insert: (roleId) => {'account_id': account.id, 'role_id': roleId},
      );
      final linkedUnits = await (_db.select(
        _db.accountUnits,
      )..where((u) => u.accountId.equals(account.id))).get();
      await _sync(
        table: 'account_units',
        links: [
          for (final u in linkedUnits) (u.id, u.unitId, u.deletedAt == null),
        ],
        wanted: assignment.unitIds,
        insert: (unitId) => {'account_id': account.id, 'unit_id': unitId},
      );
    });
  }

  /// Aligne les liens d'un compte (`id`, cible, actif) sur [wanted].
  Future<void> _sync({
    required String table,
    required List<(String, String, bool)> links,
    required Set<String> wanted,
    required Map<String, Object?> Function(String target) insert,
  }) async {
    final kept = <String>{};
    for (final (id, target, active) in links) {
      if (wanted.contains(target) && !kept.contains(target)) {
        kept.add(target);
        if (!active) await _writer.restore(table, id);
      } else if (active) {
        await _writer.delete(table, id);
      }
    }
    for (final target in wanted.difference(kept)) {
      await _writer.insert(table, insert(target));
    }
  }

  Future<AccountRow> _account(String id) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(id) & a.deletedAt.isNull())).getSingleOrNull();
    if (account == null) {
      throw const StaffActionException('Compte introuvable.');
    }
    return account;
  }

  Future<DateTime> _expiry() async {
    final days = await _sessions.intSetting('security.activation_code_days', 7);
    return _now().toUtc().add(Duration(days: days));
  }

  /// Identifiant libre : `CODE-anom`, puis `CODE-anom2`…
  Future<String> _freeUsername(String code, String first, String last) async {
    for (var i = 1; ; i++) {
      final candidate = Identifiers.username(code, first, last, index: i);
      final taken =
          await (_db.select(_db.accounts)..where(
                (a) => a.username.lower().equals(candidate.toLowerCase()),
              ))
              .getSingleOrNull();
      if (taken == null) return candidate;
    }
  }

  StaffMember _member(
    AccountRow a,
    String role,
    String service, {
    required List<String> roleNames,
    required List<String> serviceNames,
    List<String> roleIds = const [],
    List<String> unitIds = const [],
  }) {
    final (status, tone) =
        _statusLabels[a.status] ?? ('Inconnu', StatusTone.inactive);
    final name = _fullName(a);
    final label = role.isEmpty ? (a.jobTitle ?? '') : role;
    return StaffMember(
      id: a.id,
      roleNames: roleNames,
      serviceNames: serviceNames,
      roleIds: roleIds,
      unitIds: unitIds,
      username: a.username,
      accountStatus: a.status,
      initials: [
        a.lastName,
        a.firstName,
      ].where((s) => s.isNotEmpty).map((s) => s[0].toUpperCase()).join(),
      name: name,
      role: label,
      service: service,
      status: status,
      tone: tone,
      line: service == 'Tous' ? label : '$label · $service',
    );
  }

  static String _fullName(AccountRow a) => LoginName.full(
    lastName: a.lastName,
    middleName: a.middleName,
    firstName: a.firstName,
  );

  static String _loginIdentifier(AccountRow a) =>
      a.isOwner ? a.email ?? a.username : _fullName(a).toUpperCase();

  String _stateTitle(AccountRow a) => switch (a.status) {
    'pending' => 'Compte à activer',
    'disabled' => 'Compte suspendu',
    _ => 'Compte actif',
  };

  Future<String> _stateDetail(AccountRow a) async {
    if (a.status == 'pending') {
      final expires = a.activationExpiresAt;
      if (expires == null) return 'Aucun code en cours : créez-en un.';
      final days = expires.difference(_now()).inHours / 24;
      if (days <= 0) return 'Le code a expiré : créez-en un nouveau.';
      return 'Code valable encore ${days.ceil()} jour${days.ceil() > 1 ? 's' : ''}';
    }
    if (a.status == 'disabled') {
      final at = a.disabledAt;
      return at == null ? 'Suspendu' : 'Suspendu le ${_date(at)}';
    }
    final at = a.activatedAt;
    return at == null ? 'Actif' : 'Activé le ${_date(at)}';
  }

  Future<String> _statusLine(AccountRow a) async {
    final (label, _) = _statusLabels[a.status] ?? ('Inconnu', null);
    if (a.status != 'active') return label;
    final creds = await _sessions.credentials(a.id);
    final last = creds?.lastFullLoginAt;
    return last == null ? label : '$label · connecté le ${_date(last)}';
  }

  Future<String> _createdLine(AccountRow a) async {
    final creator = a.createdBy;
    final by = creator == null || creator == a.id
        ? null
        : await (_db.select(
            _db.accounts,
          )..where((x) => x.id.equals(creator))).getSingleOrNull();
    final who = by == null ? '' : ' par ${by.lastName} ${by.firstName}';
    return '${_date(a.createdAt)}$who';
  }

  /// Ce que le compte a saisi aujourd'hui.
  Future<String> _activity(String accountId) async {
    final now = _now();
    final start = DateTime(now.year, now.month, now.day).toUtc();
    Future<int> count(TableInfo<Table, Object?> table) async {
      final row = await _db
          .customSelect(
            'SELECT count(*) AS n FROM ${table.actualTableName} '
            'WHERE created_by = ? AND created_at >= ?',
            variables: [Variable(accountId), Variable<DateTime>(start)],
            readsFrom: {table},
          )
          .getSingle();
      return row.read<int>('n');
    }

    final readings = await count(_db.vitalReadings);
    final notes = await count(_db.clinicalNotes);
    return '$readings relevé${readings > 1 ? 's' : ''} · '
        '$notes transmission${notes > 1 ? 's' : ''}';
  }

  String _validity(DateTime expiresAt) {
    final days = (expiresAt.difference(_now()).inHours / 24).ceil();
    return 'Valable $days jour${days > 1 ? 's' : ''}';
  }

  static String _date(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.day)}/${two(l.month)}/${l.year}';
  }
}
