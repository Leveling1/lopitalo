import 'package:drift/drift.dart';

import 'synced_columns.dart';

// §3.7 Laboratoire et §3.8 Alertes (docs/modele-de-donnees.md).

@DataClassName('ExamRequestRow')
@TableIndex(name: 'exam_requests_patient_idx', columns: {#patientId})
@TableIndex(name: 'exam_requests_unit_idx', columns: {#performingUnitId})
class ExamRequests extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get visitId => text().nullable()();
  TextColumn get admissionId => text().nullable()();
  TextColumn get examTypeId => text()();
  TextColumn get requestingUnitId => text().nullable()();
  TextColumn get performingUnitId => text().nullable()();
  TextColumn get requestedBy => text().nullable()();
  DateTimeColumn get requestedAt => dateTime()();
  BoolColumn get isUrgent => boolean().withDefault(const Constant(false))();
  TextColumn get clinicalInfo => text().nullable()();

  /// Copie pour une lecture rapide, déduite des étapes.
  TextColumn get currentStatus =>
      text().withDefault(const Constant('requested'))();
}

/// Ajout seul : étapes d'une demande.
@DataClassName('ExamRequestEventRow')
@TableIndex(name: 'exam_request_events_request_idx', columns: {#requestId})
class ExamRequestEvents extends Table with SyncedColumns {
  TextColumn get requestId => text()();

  /// `requested`, `delivered`, `received`, `sampled`, `result_entered`,
  /// `cancelled`.
  TextColumn get event => text()();
  DateTimeColumn get at => dateTime()();
  TextColumn get byAccountId => text().nullable()();
  TextColumn get note => text().nullable()();
}

@DataClassName('ExamResultRow')
@TableIndex(name: 'exam_results_request_idx', columns: {#requestId})
class ExamResults extends Table with SyncedColumns {
  TextColumn get requestId => text()();
  TextColumn get patientId => text()();
  TextColumn get enteredBy => text().nullable()();
  DateTimeColumn get enteredAt => dateTime()();
  TextColumn get conclusion => text().nullable()();
  BoolColumn get isAbnormal => boolean().withDefault(const Constant(false))();
}

/// Ajout seul : valeurs d'un résultat.
@DataClassName('ExamResultValueRow')
@TableIndex(name: 'exam_result_values_result_idx', columns: {#resultId})
class ExamResultValues extends Table with SyncedColumns {
  TextColumn get resultId => text()();
  TextColumn get examParameterId => text().nullable()();
  RealColumn get valueNum => real().nullable()();
  TextColumn get valueText => text().nullable()();
  TextColumn get flag => text().nullable()();
}

/// Alarmes programmées à la main sur un patient.
@DataClassName('ReminderRow')
class Reminders extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get admissionId => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get dueAt => dateTime()();
  IntColumn get repeatMin => integer().nullable()();
  TextColumn get recipientKind => text()();
  TextColumn get recipientAccountId => text().nullable()();
  TextColumn get recipientRoleId => text().nullable()();
  DateTimeColumn get doneAt => dateTime().nullable()();
  TextColumn get doneBy => text().nullable()();
}
