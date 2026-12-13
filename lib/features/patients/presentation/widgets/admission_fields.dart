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
  int? stay;

  NewAdmission toAdmission(AdmissionDraft draft) => NewAdmission(
    lastName: lastName,
    firstName: firstName,
    sex: sex ?? draft.sex,
    age: age,
    reason: reason,
    history: history,
    contactPhone: contactPhone,
    levelIndex: level ?? draft.level,
    stayIndex: stay ?? draft.stayOption,
  );
}
