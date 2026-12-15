import 'package:drift/drift.dart';

import 'synced_columns.dart';

// §3.4 Accès (docs/modele-de-donnees.md, docs/securite.md §4).

/// Comptes : le propriétaire et le personnel créé par l'établissement.
@DataClassName('AccountRow')
class Accounts extends Table with SyncedColumns {
  /// Unique sur toute la plateforme (`HGR-kmbala`).
  TextColumn get username => text()();
  TextColumn get lastName => text()();

  /// Postnom.
  TextColumn get middleName => text().nullable()();
  TextColumn get firstName => text()();
  TextColumn get jobTitle => text().nullable()();

  /// Identifiant facultatif pour la connexion locale avec mot de passe.
  TextColumn get contactPhone => text().nullable()();

  /// Propriétaire seulement.
  TextColumn get email => text().nullable()();

  /// Propriétaire seulement : compte du fournisseur d'authentification.
  TextColumn get authProviderId => text().nullable()();
  BoolColumn get isOwner => boolean().withDefault(const Constant(false))();

  /// Empreinte Argon2id (format PHC), vide tant que le compte n'est pas activé.
  TextColumn get passwordHash => text().nullable()();
  TextColumn get activationCodeHash => text().nullable()();
  DateTimeColumn get activationExpiresAt => dateTime().nullable()();
  IntColumn get activationAttempts =>
      integer().withDefault(const Constant(0))();

  /// `pending`, `active` ou `disabled`.
  TextColumn get status => text().withDefault(const Constant('pending'))();
  DateTimeColumn get activatedAt => dateTime().nullable()();
  DateTimeColumn get disabledAt => dateTime().nullable()();
}

@DataClassName('RoleRow')
class Roles extends Table with SyncedColumns {
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();

  /// `own_units`, `selected_units` ou `establishment`.
  TextColumn get scope => text()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('RolePermissionRow')
class RolePermissions extends Table with SyncedColumns {
  TextColumn get roleId => text()();
  TextColumn get permissionCode => text()();
}

@DataClassName('AccountRoleRow')
class AccountRoles extends Table with SyncedColumns {
  TextColumn get accountId => text()();
  TextColumn get roleId => text()();
}

@DataClassName('AccountUnitRow')
class AccountUnits extends Table with SyncedColumns {
  TextColumn get accountId => text()();
  TextColumn get unitId => text()();
}

/// Téléphones et navigateurs enrôlés.
@DataClassName('DeviceRow')
class Devices extends Table with SyncedColumns {
  TextColumn get accountId => text().nullable()();

  /// `android`, `ios`, `web`, `windows`…
  TextColumn get platform => text()();
  TextColumn get label => text().nullable()();

  /// Clé publique Ed25519, en base64.
  TextColumn get publicKey => text()();
  TextColumn get tokenHash => text().nullable()();
  DateTimeColumn get enrolledAt => dateTime()();
  TextColumn get enrolledBy => text().nullable()();
  DateTimeColumn get lastSyncAt => dateTime().nullable()();
  DateTimeColumn get revokedAt => dateTime().nullable()();
}
