import 'package:drift/drift.dart';

import 'synced_columns.dart';

// §3.3 Organisation (docs/modele-de-donnees.md).

/// Arbre des unités : pôle, service, labo, administration.
@DataClassName('UnitRow')
class Units extends Table with SyncedColumns {
  TextColumn get parentId => text().nullable()();

  /// `pole`, `care`, `technical` ou `admin`.
  TextColumn get kind => text()();
  TextColumn get name => text()();
  TextColumn get shortName => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get archivedAt => dateTime().nullable()();
}

@DataClassName('RoomRow')
class Rooms extends Table with SyncedColumns {
  TextColumn get unitId => text()();
  TextColumn get name => text()();
  TextColumn get prefix => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get archivedAt => dateTime().nullable()();
}

/// Lits. L'occupation se lit dans `bed_assignments`.
@DataClassName('BedRow')
class Beds extends Table with SyncedColumns {
  TextColumn get roomId => text()();
  TextColumn get label => text()();

  /// `in_service` ou `out_of_service`.
  TextColumn get status => text().withDefault(const Constant('in_service'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get archivedAt => dateTime().nullable()();
}
