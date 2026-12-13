/// Service affiché et dossier ouvert, partagés par les features cliniques.
///
/// Rempli par les features `patients` et `ward` (ouverture d'un dossier,
/// changement de service), lu par `vitals`, `lab`, `handover`, `audit`.
class ClinicalContext {
  /// Service affiché ; `null` : le premier service de soins du compte.
  String? unitId;

  /// Patient dont le dossier est ouvert.
  String? patientId;

  /// Séjour en cours de ce patient, s'il est hospitalisé.
  String? admissionId;

  /// Lit choisi sur le plan pour une admission.
  String? bedId;

  void openPatient(String patientId, {String? admissionId}) {
    this.patientId = patientId;
    this.admissionId = admissionId;
  }

  void clear() {
    unitId = null;
    patientId = null;
    admissionId = null;
    bedId = null;
  }
}
