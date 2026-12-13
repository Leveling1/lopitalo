/// Profil clinique indépendant des noms et de l'organisation des services.
class SurveillanceProfile {
  const SurveillanceProfile({this.vitalCodes, this.pediatricAdmission = false});
  final List<String>? vitalCodes;
  final bool pediatricAdmission;

  static const surgery = SurveillanceProfile(
    vitalCodes: ['bp', 'pulse', 'resp', 'temp', 'spo2'],
  );
  static const internalMedicine = SurveillanceProfile(
    vitalCodes: [
      'bp',
      'pulse',
      'resp',
      'temp',
      'spo2',
      'glucose',
      'weight',
      'diuresis',
    ],
  );
  static const pediatrics = SurveillanceProfile(
    vitalCodes: [
      'bp',
      'pulse',
      'resp',
      'temp',
      'spo2',
      'glucose',
      'weight',
      'height',
      'muac',
      'head_circumference',
      'diuresis',
    ],
    pediatricAdmission: true,
  );
}
