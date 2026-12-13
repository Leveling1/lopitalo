import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

/// Saisie du formulaire d'admission (état des champs, sans règle métier).
class AdmissionFields {
  String lastName = '';
  String firstName = '';
  int? sex;
  String age = '';
  String reason = '';
  String history = '';
  String? contactPhone;
  int? level;

  NewAdmission toAdmission(
    AdmissionDraft draft, {
    DateTime? plannedDischargeAt,
  }) => NewAdmission(
    lastName: lastName,
    firstName: firstName,
    sex: sex ?? -1,
    age: age,
    reason: reason,
    history: history,
    contactPhone: contactPhone,
    levelIndex: level ?? draft.level,
    plannedDischargeAt: plannedDischargeAt,
  );
}
