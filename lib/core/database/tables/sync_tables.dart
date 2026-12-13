import 'package:drift/drift.dart';

// §3.9 Synchronisation et historique, §3.10 Sur l'appareil seulement
// (docs/modele-de-donnees.md).

/// Ajout seul : journal de toutes les modifications. Sert d'historique.
@DataClassName('OpRow')
@TableIndex(name: 'ops_device_hlc_idx', columns: {#deviceId, #hlc})
@TableIndex(name: 'ops_row_idx', columns: {#targetTable, #rowId})
class Ops extends Table {
  TextColumn get id => text()();
  TextColumn get establishmentId => text()();
  TextColumn get hlc => text()();
  TextColumn get deviceId => text()();
  TextColumn get accountId => text().nullable()();
  TextColumn get targetTable => text().named('table_name')();
  TextColumn get rowId => text()();

  /// `insert`, `update` ou `delete`.
  TextColumn get action => text()();

  /// Valeurs modifiées, au format SQL (`{"colonne": valeur}`).
  TextColumn get changesJson => text()();
  IntColumn get schemaVersion => integer()();

  /// Signature Ed25519 de l'appareil, en base64.
  TextColumn get signature => text()();
  DateTimeColumn get serverReceivedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Ajout seul : qui a ouvert quel dossier (docs/securite.md §11.2).
@DataClassName('RecordAccessLogRow')
@TableIndex(name: 'record_access_patient_idx', columns: {#patientId})
@TableIndex(name: 'record_access_account_idx', columns: {#accountId})
class RecordAccessLogs extends Table {
  TextColumn get id => text()();
  TextColumn get establishmentId => text()();
  TextColumn get patientId => text()();
  TextColumn get visitId => text().nullable()();
  TextColumn get admissionId => text().nullable()();
  TextColumn get accountId => text()();
  TextColumn get deviceId => text()();
  DateTimeColumn get openedAt => dateTime()();

  /// `file`, `vitals`, `lab_results`, `notes`, `history`, `export`, `print`.
  TextColumn get context => text()();
  TextColumn get signature => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Sur l'appareil seulement : horloge de chaque champ, pour fusionner champ
/// par champ (la valeur la plus récente gagne).
@DataClassName('FieldVersionRow')
class FieldVersions extends Table {
  TextColumn get targetTable => text().named('table_name')();
  TextColumn get rowId => text()();
  TextColumn get field => text()();
  TextColumn get hlc => text()();

  @override
  Set<Column<Object>> get primaryKey => {targetTable, rowId, field};
}

/// Sur l'appareil seulement : la session ouverte. Une seule ligne.
@DataClassName('LocalSessionRow')
class LocalSession extends Table {
  /// Préférence de cet appareil, jamais synchronisée.
  IntColumn get textSize => integer().withDefault(const Constant(0))();
  IntColumn get slot => integer().withDefault(const Constant(0))();
  TextColumn get establishmentId => text()();
  TextColumn get deviceId => text()();

  /// Code court de l'appareil, utilisé dans les n° provisoires (`A3`).
  TextColumn get deviceCode => text()();
  TextColumn get accountId => text().nullable()();
  DateTimeColumn get unlockedUntil => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {slot};
}

/// Sur l'appareil seulement : compteurs de sécurité d'un compte.
@DataClassName('LocalCredentialRow')
class LocalCredentials extends Table {
  TextColumn get accountId => text()();
  IntColumn get passwordErrors => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastFullLoginAt => dateTime().nullable()();
  DateTimeColumn get lastSyncAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {accountId};
}

/// Sur l'appareil seulement : vecteur de versions.
@DataClassName('SyncStateRow')
class SyncState extends Table {
  TextColumn get originDeviceId => text()();
  TextColumn get lastHlc => text()();

  @override
  Set<Column<Object>> get primaryKey => {originDeviceId};
}

/// Sur l'appareil seulement : appareils croisés.
@DataClassName('SyncPeerRow')
class SyncPeers extends Table {
  TextColumn get peerDeviceId => text()();
  DateTimeColumn get lastExchangeAt => dateTime()();

  /// `lan`, `qr` ou `server`.
  TextColumn get transport => text()();
  IntColumn get sentCount => integer().withDefault(const Constant(0))();
  IntColumn get receivedCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {peerDeviceId};
}

/// Sur l'appareil seulement : alarmes programmées dans le système.
@DataClassName('ScheduledNotificationRow')
class ScheduledNotifications extends Table {
  IntColumn get osId => integer()();
  TextColumn get kind => text()();
  TextColumn get refId => text()();
  DateTimeColumn get fireAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {osId};
}

/// Sur l'appareil seulement : boîte de notifications du compte.
@DataClassName('NotificationRow')
class Notifications extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text()();
  TextColumn get type => text()();
  TextColumn get patientId => text().nullable()();
  TextColumn get refTable => text().nullable()();
  TextColumn get refId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get readAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Acquittements par backend : changer de serveur ne perd pas la file d'envoi.
class BackendSyncReceipts extends Table {
  TextColumn get backendId => text()();
  TextColumn get operationId => text()();
  DateTimeColumn get receivedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {backendId, operationId};
}

/// Curseur opaque, état et verrou partagés avec l'isolate d'arrière-plan.
class BackendSyncCheckpoints extends Table {
  TextColumn get backendId => text()();
  TextColumn get establishmentId => text()();
  TextColumn get deviceId => text()();
  TextColumn get cursor => text().nullable()();
  TextColumn get leaseOwner => text().nullable()();
  DateTimeColumn get leaseUntil => dateTime().nullable()();
  DateTimeColumn get lastSuccessAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {backendId, establishmentId, deviceId};
}
