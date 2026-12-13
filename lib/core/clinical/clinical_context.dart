import 'dart:async';

/// Ce qui vient de changer dans le contexte clinique.
enum ClinicalChange {
  /// Connexion, déconnexion : tout est à relire (ou à oublier).
  session,

  /// Autre service affiché.
  unit,

  /// Autre dossier ouvert.
  patient,

  /// Demande choisie pour une saisie directe au laboratoire.
  examRequest,

  /// Nouvelle saisie (relevé, admission, examen, transmission…).
  data,

  /// Les droits et la session doivent refléter la copie reçue du serveur.
  access,
}

/// Service affiché et dossier ouvert, partagés par les features cliniques.
///
/// Rempli par les features `patients` et `ward` (ouverture d'un dossier,
/// changement de service), lu par `vitals`, `lab`, `handover`, `audit`.
/// Chaque changement est annoncé dans [changes] : les blocs relisent alors
/// leurs données.
class ClinicalContext {
  final _changes = StreamController<ClinicalChange>.broadcast();

  Stream<ClinicalChange> get changes => _changes.stream;

  /// Service affiché ; `null` : le premier service de soins du compte.
  String? _unitId;
  String? get unitId => _unitId;
  set unitId(String? value) {
    if (value == _unitId) return;
    _unitId = value;
    notify(ClinicalChange.unit);
  }

  /// Patient dont le dossier est ouvert.
  String? patientId;

  /// Séjour en cours de ce patient, s'il est hospitalisé.
  String? admissionId;

  /// Lit choisi sur le plan pour une admission.
  String? bedId;

  /// Demande choisie depuis une autre feature, sans importer le bloc du labo.
  String? examRequestId;

  void openExamRequest(String requestId) {
    examRequestId = requestId;
    notify(ClinicalChange.examRequest);
  }

  void openPatient(String patientId, {String? admissionId}) {
    final changed =
        patientId != this.patientId || admissionId != this.admissionId;
    this.patientId = patientId;
    this.admissionId = admissionId;
    if (changed) notify(ClinicalChange.patient);
  }

  void notify(ClinicalChange change) => _changes.add(change);

  void clear() {
    _unitId = null;
    patientId = null;
    admissionId = null;
    bedId = null;
    examRequestId = null;
    notify(ClinicalChange.session);
  }
}
