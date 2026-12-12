import 'package:drift/drift.dart';

/// Colonnes présentes dans toutes les tables synchronisées.
///
/// Voir docs/modele-de-donnees.md §2. Les identifiants sont des UUID créés sur
/// l'appareil : jamais de compteur auto-incrémenté, sinon deux appareils hors
/// ligne créeraient le même numéro.
mixin SyncedColumns on Table {
  /// UUID créé sur l'appareil.
  TextColumn get id => text()();

  /// Établissement propriétaire de la ligne.
  TextColumn get establishmentId => text()();

  DateTimeColumn get createdAt => dateTime()();

  /// Compte qui a créé la ligne.
  TextColumn get createdBy => text().nullable()();

  /// Horloge HLC de la dernière modification.
  TextColumn get updatedAt => text()();

  TextColumn get updatedBy => text().nullable()();

  /// Appareil d'origine de la dernière modification.
  TextColumn get deviceId => text()();

  /// Suppression logique : on n'efface jamais vraiment une ligne.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
