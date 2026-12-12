import 'package:drift/drift.dart';

import 'synced_columns.dart';

// §3.6 Patients et santé (docs/modele-de-donnees.md).
// Toutes les données de santé sont rattachées au patient ; `visit_id` et
// `admission_id` sont facultatifs.

@DataClassName('PatientRow')
@TableIndex(name: 'patients_name_idx', columns: {#lastName, #firstName})
class Patients extends Table with SyncedColumns {
  /// Donné par l'appareil à la création (`P-A3-0042`).
  TextColumn get provisionalNumber => text()();

  /// Attribué par le serveur à la synchronisation.
  TextColumn get fileNumber => text().nullable()();
  DateTimeColumn get fileNumberAssignedAt => dateTime().nullable()();
  TextColumn get lastName => text()();
  TextColumn get middleName => text().nullable()();
  TextColumn get firstName => text()();

  /// `F`, `M` ou vide.
  TextColumn get sex => text().nullable()();
  DateTimeColumn get birthDate => dateTime().nullable()();
  BoolColumn get birthDateEstimated =>
      boolean().withDefault(const Constant(false))();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get contactName => text().nullable()();
  TextColumn get contactPhone => text().nullable()();
  TextColumn get contactRelation => text().nullable()();
  TextColumn get bloodGroup => text().nullable()();

  /// `active`, `deceased` ou `archived`.
  TextColumn get status => text().withDefault(const Constant('active'))();
  DateTimeColumn get deceasedAt => dateTime().nullable()();
  TextColumn get mergedIntoId => text().nullable()();
}

@DataClassName('VisitRow')
@TableIndex(name: 'visits_patient_idx', columns: {#patientId})
class Visits extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get unitId => text()();
  TextColumn get visitTypeId => text().nullable()();
  TextColumn get reason => text().nullable()();
  TextColumn get complaints => text().nullable()();
  TextColumn get examinationNotes => text().nullable()();
  TextColumn get seenBy => text().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();

  /// `home`, `admitted` ou `referred`.
  TextColumn get outcome => text().nullable()();
  TextColumn get admissionId => text().nullable()();
}

@DataClassName('AdmissionRow')
@TableIndex(name: 'admissions_patient_idx', columns: {#patientId})
@TableIndex(name: 'admissions_unit_idx', columns: {#unitId})
class Admissions extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get unitId => text()();
  TextColumn get visitId => text().nullable()();
  DateTimeColumn get admittedAt => dateTime()();
  TextColumn get admittedBy => text().nullable()();
  TextColumn get responsibleAccountId => text().nullable()();
  TextColumn get reason => text().nullable()();
  TextColumn get complaints => text().nullable()();
  TextColumn get intervention => text().nullable()();
  TextColumn get priorityLevelId => text().nullable()();
  IntColumn get unseenDelayMin => integer().nullable()();
  DateTimeColumn get plannedDischargeAt => dateTime().nullable()();
  TextColumn get statusId => text().nullable()();
  DateTimeColumn get dischargedAt => dateTime().nullable()();
  TextColumn get dischargedBy => text().nullable()();
  TextColumn get dischargeSummary => text().nullable()();
}

/// Ajout seul : historique des lits d'un séjour.
@DataClassName('BedAssignmentRow')
@TableIndex(name: 'bed_assignments_admission_idx', columns: {#admissionId})
@TableIndex(name: 'bed_assignments_bed_idx', columns: {#bedId})
class BedAssignments extends Table with SyncedColumns {
  TextColumn get admissionId => text()();
  TextColumn get bedId => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  TextColumn get assignedBy => text().nullable()();
}

@DataClassName('DiagnosisRow')
@TableIndex(name: 'diagnoses_patient_idx', columns: {#patientId})
class Diagnoses extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get visitId => text().nullable()();
  TextColumn get admissionId => text().nullable()();
  TextColumn get label => text()();
  TextColumn get icd10Code => text().nullable()();

  /// `suspected` ou `confirmed`.
  TextColumn get certainty => text().withDefault(const Constant('confirmed'))();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();

  /// `active`, `resolved` ou `chronic`.
  TextColumn get status => text().withDefault(const Constant('active'))();
  DateTimeColumn get diagnosedAt => dateTime()();
  TextColumn get diagnosedBy => text().nullable()();
  DateTimeColumn get resolvedAt => dateTime().nullable()();
  TextColumn get notes => text().nullable()();
}

@DataClassName('MedicalHistoryRow')
class MedicalHistory extends Table with SyncedColumns {
  TextColumn get patientId => text()();

  /// `medical`, `surgical`, `obstetric`, `family` ou `lifestyle`.
  TextColumn get category => text()();
  TextColumn get label => text()();
  TextColumn get details => text().nullable()();
  IntColumn get sinceYear => integer().nullable()();
}

@DataClassName('AllergyRow')
class Allergies extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get substance => text()();
  TextColumn get reaction => text().nullable()();
  TextColumn get severity => text().nullable()();
}

/// Ajout seul : un relevé (qui, quand).
@DataClassName('VitalReadingRow')
@TableIndex(name: 'vital_readings_patient_idx', columns: {#patientId, #takenAt})
class VitalReadings extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get visitId => text().nullable()();
  TextColumn get admissionId => text().nullable()();
  DateTimeColumn get takenAt => dateTime()();
  TextColumn get takenBy => text().nullable()();
  TextColumn get note => text().nullable()();
}

/// Ajout seul : les valeurs d'un relevé.
@DataClassName('VitalValueRow')
@TableIndex(name: 'vital_values_reading_idx', columns: {#readingId})
class VitalValues extends Table with SyncedColumns {
  TextColumn get readingId => text()();
  TextColumn get parameterId => text()();
  RealColumn get valueNum => real().nullable()();

  /// Diastolique pour la TA.
  RealColumn get valueNum2 => real().nullable()();
  TextColumn get valueText => text().nullable()();

  /// `normal`, `low`, `high` ou `critical`.
  TextColumn get flag => text().nullable()();
}

/// Ajout seul : conduite à tenir et surveillance. La dernière ligne compte.
@DataClassName('CarePlanRow')
@TableIndex(name: 'care_plans_patient_idx', columns: {#patientId})
class CarePlans extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get admissionId => text().nullable()();
  TextColumn get visitId => text().nullable()();

  /// `care_plan` ou `monitoring`.
  TextColumn get kind => text()();
  TextColumn get content => text()();
  DateTimeColumn get writtenAt => dateTime()();
}

/// Ajout seul : transmissions, notes infirmières, observations.
@DataClassName('ClinicalNoteRow')
@TableIndex(name: 'clinical_notes_patient_idx', columns: {#patientId})
class ClinicalNotes extends Table with SyncedColumns {
  TextColumn get patientId => text()();
  TextColumn get admissionId => text().nullable()();
  TextColumn get unitId => text().nullable()();
  TextColumn get kind => text()();
  TextColumn get content => text()();
  DateTimeColumn get writtenAt => dateTime()();
}

@DataClassName('CustomFieldValueRow')
class CustomFieldValues extends Table with SyncedColumns {
  TextColumn get fieldId => text()();
  TextColumn get targetId => text()();
  TextColumn get value => text().nullable()();
}
