import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/entities/pediatric_admission.dart';

import '../../support/clinic_stack.dart';

PatientsLocalDataSource patientsSource(ClinicStack s, {DateTime? now}) =>
    PatientsLocalDataSource(
      manager: s.t.manager,
      writer: s.t.writer,
      reader: s.reader,
      context: s.clinical,
      device: s.t.context,
      current: s.current,
      sessions: s.sessions,
      now: now == null ? null : () => now,
    );

/// Admission fictive.
NewAdmission fakeAdmission({
  DateTime? plannedDischargeAt,
  DateTime? birthDate,
  PediatricAdmission? pediatric,
  String lastName = 'Testeur',
  String firstName = 'Paul',
  int sex = 0,
  String age = '34',
  String reason = 'Douleur abdominale',
  int level = 2,
  String history = '',
}) => NewAdmission(
  lastName: lastName,
  firstName: firstName,
  sex: sex,
  age: age,
  reason: reason,
  history: history,
  contactPhone: null,
  levelIndex: level,
  plannedDischargeAt: plannedDischargeAt,
  birthDate: birthDate,
  pediatric: pediatric,
);
