import 'package:drift/drift.dart';

import 'synced_columns.dart';

// §3.5 Paramétrage clinique (docs/modele-de-donnees.md).

@DataClassName('PriorityLevelRow')
class PriorityLevels extends Table with SyncedColumns {
  TextColumn get name => text()();

  /// `standard`, `watch` ou `urgent` (voir PriorityTone).
  TextColumn get tone => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get defaultUnseenDelayMin => integer().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
}

@DataClassName('AdmissionStatusRow')
class AdmissionStatuses extends Table with SyncedColumns {
  TextColumn get label => text()();

  /// `active` ou `ended`.
  TextColumn get baseState => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('VisitTypeRow')
class VisitTypes extends Table with SyncedColumns {
  TextColumn get name => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('VitalParameterRow')
class VitalParameters extends Table with SyncedColumns {
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get shortName => text().nullable()();
  TextColumn get unit => text().nullable()();

  /// `number`, `pair` (TA), `scale` ou `text`.
  TextColumn get valueType => text()();
  IntColumn get decimals => integer().withDefault(const Constant(0))();
  BoolColumn get showChart => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get archivedAt => dateTime().nullable()();
}

@DataClassName('VitalNormalRangeRow')
class VitalNormalRanges extends Table with SyncedColumns {
  TextColumn get parameterId => text()();
  TextColumn get sex => text().nullable()();
  IntColumn get ageMinDays => integer().nullable()();
  IntColumn get ageMaxDays => integer().nullable()();
  RealColumn get normalLow => real().nullable()();
  RealColumn get normalHigh => real().nullable()();
  RealColumn get criticalLow => real().nullable()();
  RealColumn get criticalHigh => real().nullable()();
}

@DataClassName('ExamTypeRow')
class ExamTypes extends Table with SyncedColumns {
  TextColumn get name => text()();
  TextColumn get code => text().nullable()();
  TextColumn get performingUnitId => text().nullable()();

  /// `text`, `numeric`, `choice` ou `panel`.
  TextColumn get resultKind => text()();
  IntColumn get urgentReminderMin => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get archivedAt => dateTime().nullable()();
}

@DataClassName('ExamParameterRow')
class ExamParameters extends Table with SyncedColumns {
  TextColumn get examTypeId => text()();
  TextColumn get name => text()();
  TextColumn get unit => text().nullable()();
  TextColumn get valueType => text()();
  TextColumn get choicesJson => text().nullable()();
  RealColumn get normalLow => real().nullable()();
  RealColumn get normalHigh => real().nullable()();

  /// Une glycémie du labo alimente la même courbe que celle du service.
  TextColumn get vitalParameterId => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('AlertRuleRow')
class AlertRules extends Table with SyncedColumns {
  TextColumn get alertType => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get delayMin => integer().nullable()();
  IntColumn get repeatMin => integer().nullable()();

  /// `responsible`, `unit_team` ou `role`.
  TextColumn get recipientKind => text()();
  TextColumn get recipientRoleId => text().nullable()();
}

@DataClassName('CustomFieldRow')
class CustomFields extends Table with SyncedColumns {
  TextColumn get unitId => text().nullable()();

  /// `patient`, `visit` ou `admission`.
  TextColumn get target => text()();
  TextColumn get key => text()();
  TextColumn get label => text()();
  TextColumn get fieldType => text()();
  BoolColumn get isRequired => boolean().withDefault(const Constant(false))();
  TextColumn get optionsJson => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}
