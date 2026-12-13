import 'package:drift/drift.dart';

import 'tables/access_tables.dart';
import 'tables/clinical_config_tables.dart';
import 'tables/establishment_tables.dart';
import 'tables/lab_tables.dart';
import 'tables/organization_tables.dart';
import 'tables/patient_tables.dart';
import 'tables/sync_tables.dart';

part 'app_database.g.dart';

/// Base locale de l'appareil : la seule source de vérité de l'application.
///
/// Chiffrée en entier (voir docs/securite.md §7). L'interface ne lit et
/// n'écrit que dans cette base ; la synchronisation se fait à part.
/// Toutes les écritures des tables synchronisées passent par `LocalWriter`,
/// qui ajoute la modification au journal `ops`.
@DriftDatabase(
  tables: [
    // Plateforme et établissement
    Permissions,
    EstablishmentTemplates,
    Establishments,
    EstablishmentSettings,
    EstablishmentModules,
    // Organisation
    Units,
    Rooms,
    Beds,
    // Accès
    Accounts,
    Roles,
    RolePermissions,
    AccountRoles,
    AccountUnits,
    Devices,
    // Paramétrage clinique
    PriorityLevels,
    AdmissionStatuses,
    VisitTypes,
    VitalParameters,
    VitalNormalRanges,
    ExamTypes,
    ExamParameters,
    AlertRules,
    CustomFields,
    // Patients et santé
    Patients,
    Visits,
    Admissions,
    BedAssignments,
    Diagnoses,
    MedicalHistory,
    Allergies,
    VitalReadings,
    VitalValues,
    CarePlans,
    ClinicalNotes,
    CustomFieldValues,
    // Laboratoire et alertes
    ExamRequests,
    ExamRequestEvents,
    ExamResults,
    ExamResultValues,
    Reminders,
    // Synchronisation et historique
    Ops,
    RecordAccessLogs,
    // Sur l'appareil seulement
    FieldVersions,
    LocalSession,
    LocalCredentials,
    SyncState,
    SyncPeers,
    ScheduledNotifications,
    Notifications,
    BackendSyncReceipts,
    BackendSyncCheckpoints,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Version du schéma, aussi écrite dans chaque modification du journal.
  static const int currentSchemaVersion = 3;

  @override
  int get schemaVersion => currentSchemaVersion;

  /// Tables qui ne quittent jamais l'appareil.
  static const Set<String> localOnlyTables = {
    'field_versions',
    'local_session',
    'local_credentials',
    'sync_state',
    'sync_peers',
    'scheduled_notifications',
    'notifications',
    'backend_sync_receipts',
    'backend_sync_checkpoints',
  };

  /// Tables en ajout seul : on ajoute des lignes, on ne les modifie jamais.
  static const Set<String> appendOnlyTables = {
    'bed_assignments',
    'vital_readings',
    'vital_values',
    'care_plans',
    'clinical_notes',
    'exam_request_events',
    'exam_result_values',
  };

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(localSession, localSession.textSize);
      if (from < 3) {
        await m.createTable(backendSyncReceipts);
        await m.createTable(backendSyncCheckpoints);
      }
    },
    beforeOpen: (details) async {
      // Les clés étrangères ne sont pas imposées sur l'appareil : avec la
      // synchronisation, un enfant peut arriver avant son parent. La séparation
      // des établissements est garantie par LocalWriter et par le serveur.
      await customStatement('PRAGMA foreign_keys = OFF');
    },
  );
}
