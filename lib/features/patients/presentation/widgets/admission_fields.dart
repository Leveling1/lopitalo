import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import '../../domain/entities/pediatric_admission.dart';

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
  DateTime? birthDate;
  String contactName = '';
  String gestationalAge = '';
  String birthWeight = '';
  String feeding = '';
  String vaccination = '';
  String nutrition = '';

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
    birthDate: draft.pediatric ? birthDate : null,
    pediatric: draft.pediatric
        ? PediatricAdmission(
            contactName: contactName,
            gestationalAge: gestationalAge,
            birthWeight: birthWeight,
            feeding: feeding,
            vaccination: vaccination,
            nutrition: nutrition,
          )
        : null,
  );
}
