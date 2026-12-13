import 'package:drift/drift.dart';

import '../../access/app_access.dart';
import '../../access/current_account.dart';
import '../../access/permissions.dart';
import '../../enums/enums.dart';
import '../../session/session.dart';
import '../app_database.dart';
import '../database_manager.dart';

/// Lit un compte dans la base : ses droits, son périmètre, sa session.
///
/// Partagé par `auth` (connexion), `establishment` (inscription) et `users`.
class AccountDirectory {
  AccountDirectory(this._manager);

  final DatabaseManager _manager;

  AppDatabase get _db => _manager.db;

  Future<AccountRow?> findByUsername(String username) {
    final normalized = username.trim().toLowerCase();
    return (_db.select(_db.accounts)..where(
          (a) => a.username.lower().equals(normalized) & a.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  Future<AccountRow?> findById(String id) => (_db.select(
    _db.accounts,
  )..where((a) => a.id.equals(id))).getSingleOrNull();

  /// Rôles actifs du compte.
  Future<List<RoleRow>> rolesOf(String accountId) {
    final query =
        _db.select(_db.roles).join([
          innerJoin(
            _db.accountRoles,
            _db.accountRoles.roleId.equalsExp(_db.roles.id) &
                _db.accountRoles.deletedAt.isNull(),
          ),
        ])..where(
          _db.accountRoles.accountId.equals(accountId) &
              _db.roles.deletedAt.isNull(),
        );
    return query.map((r) => r.readTable(_db.roles)).get();
  }

  /// Droits et périmètre du compte.
  Future<CurrentAccount> loadAccount(String accountId) async {
    final account = await findById(accountId);
    if (account == null) throw StateError('Compte introuvable');
    final roles = await rolesOf(accountId);
    final roleIds = roles.map((r) => r.id).toList();
    final permissions = roleIds.isEmpty
        ? <String>{}
        : (await (_db.select(_db.rolePermissions)..where(
                    (p) => p.roleId.isIn(roleIds) & p.deletedAt.isNull(),
                  ))
                  .get())
              .map((p) => p.permissionCode)
              .toSet();
    final units =
        await (_db.select(_db.accountUnits)..where(
              (u) => u.accountId.equals(accountId) & u.deletedAt.isNull(),
            ))
            .get();
    return CurrentAccount(
      accountId: account.id,
      establishmentId: account.establishmentId,
      permissions: permissions,
      wholeEstablishment:
          account.isOwner ||
          roles.any((r) => r.scope == RoleScopes.establishment),
      unitIds: units.map((u) => u.unitId).toSet(),
      isOwner: account.isOwner,
    );
  }

  /// Session affichée par l'interface (nom, rôle, service…).
  Future<Session> buildSession(String accountId) async {
    final account = await findById(accountId);
    if (account == null) throw StateError('Compte introuvable');
    final current = await loadAccount(accountId);
    final roles = await rolesOf(accountId);
    final access = accessOf(current);
    final establishment = await (_db.select(
      _db.establishments,
    )..where((e) => e.id.equals(account.establishmentId))).getSingle();
    final careUnits =
        await (_db.select(_db.units)
              ..where(
                (u) =>
                    u.kind.equals('care') &
                    u.deletedAt.isNull() &
                    u.archivedAt.isNull(),
              )
              ..orderBy([(u) => OrderingTerm.asc(u.sortOrder)]))
            .get();
    final allUnits = await (_db.select(
      _db.units,
    )..where((u) => u.deletedAt.isNull())).get();
    final visible = current.wholeEstablishment
        ? careUnits
        : careUnits.where((u) => current.unitIds.contains(u.id)).toList();
    final own = allUnits.where((u) => current.unitIds.contains(u.id));
    final serviceName = own.isNotEmpty
        ? own.first.name
        : (visible.isNotEmpty && !current.wholeEstablishment
              ? visible.first.name
              : "Tout l'établissement");
    return Session(
      workspace: access.workspace,
      initials: _initials(account.lastName, account.firstName),
      fullName: '${account.lastName} ${account.firstName}'.trim(),
      roleLabel: roles.isEmpty
          ? (account.jobTitle ?? '')
          : roles.map((r) => r.name).join(' · '),
      serviceName: serviceName,
      establishmentName: establishment.name,
      serviceOptions: visible.map((u) => u.name).toList(),
      syncStatus: 'Hors ligne',
      access: access,
    );
  }

  /// Droits vus par l'interface (menu, écrans, boutons, accueil).
  static AppAccess accessOf(CurrentAccount account) => AppAccess(
    permissions: account.permissions,
    wholeEstablishment: account.wholeEstablishment,
  );

  /// Espace de travail ouvert après la connexion, d'après les droits.
  static WorkspaceKind workspaceFor(CurrentAccount account) =>
      accessOf(account).workspace;

  static String _initials(String last, String first) {
    String head(String s) => s.trim().isEmpty ? '' : s.trim()[0].toUpperCase();
    return '${head(last)}${head(first)}';
  }
}
