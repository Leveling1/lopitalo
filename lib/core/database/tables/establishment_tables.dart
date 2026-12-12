import 'package:drift/drift.dart';

import 'synced_columns.dart';

// §3.1 Plateforme et §3.2 Établissement (docs/modele-de-donnees.md).

/// Catalogue des permissions, fixé par le code (sans établissement).
@DataClassName('PermissionRow')
class Permissions extends Table {
  TextColumn get code => text()();
  TextColumn get module => text()();
  TextColumn get label => text()();

  @override
  Set<Column<Object>> get primaryKey => {code};
}

/// Modèles d'établissement (sans établissement).
@DataClassName('EstablishmentTemplateRow')
class EstablishmentTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  IntColumn get version => integer()();
  TextColumn get contentJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// L'établissement. `establishment_id` vaut son propre `id`.
@DataClassName('EstablishmentRow')
class Establishments extends Table with SyncedColumns {
  /// Unique sur toute la plateforme, préfixe des identifiants (`HGR`).
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get country => text().nullable()();
  TextColumn get city => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get timezone => text()();
  TextColumn get locale => text().withDefault(const Constant('fr'))();
  TextColumn get logoPath => text().nullable()();
  TextColumn get templateId => text().nullable()();

  /// `active` ou `suspended`.
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get ownerAccountId => text().nullable()();
}

@DataClassName('EstablishmentSettingRow')
class EstablishmentSettings extends Table with SyncedColumns {
  TextColumn get key => text()();
  TextColumn get valueJson => text()();
}

@DataClassName('EstablishmentModuleRow')
class EstablishmentModules extends Table with SyncedColumns {
  TextColumn get moduleCode => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get settingsJson => text().nullable()();
}
