import 'package:equatable/equatable.dart';
import 'clinical_followup.dart';
import 'pediatric_admission.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Constante relevée et son interprétation.
class VitalReading extends Equatable {
  const VitalReading(this.label, this.value, this.flag, {this.alert = false});

  final String label;
  final String value;
  final String flag;
  final bool alert;

  @override
  List<Object?> get props => [label, value, flag, alert];
}

/// Niveau de priorité de l'établissement, avec son délai d'alarme.
class PriorityLevel extends Equatable {
  const PriorityLevel(this.label, this.tone, this.alarm, {this.id = ""});

  final String id;

  final String label;
  final PriorityTone tone;
  final String alarm;

  @override
  List<Object?> get props => [id, label, tone, alarm];
}

/// Séjour : dates et événements de la frise.
class Stay extends Equatable {
  const Stay({
    this.hasPlannedEnd = false,
    required this.start,
    required this.end,
    required this.days,
    required this.today,
    required this.todayLabel,
    required this.events,
  });

  final bool hasPlannedEnd;
  bool get hasTimeline => hasPlannedEnd && days > 1;

  final String start;
  final String end;
  final int days;
  final double today;
  final String todayLabel;
  final List<(double, String)> events;

  @override
  List<Object?> get props => [start, end, days, today, hasPlannedEnd];
}

/// Fiche d'un patient hospitalisé.
class PatientFile extends Equatable {
  const PatientFile({
    this.archived = false,
    this.admissionDetails = const [],
    this.medicalHistory = const [],
    this.editInput,
    this.priorityLevels = const [],
    this.priorityId,
    this.canAddClinical = false,
    this.clinicalSections = ClinicalSection.rubrics,
    this.clinicalHistory = const [],
    this.clinicalSummary = const [],
    this.clinicalSheets = const [],
    required this.patientId,
    required this.admissionId,
    required this.unseen,
    required this.name,
    required this.bed,
    required this.service,
    required this.fileNumber,
    required this.priority,
    required this.tone,
    required this.tags,
    required this.diagnosis,
    required this.stay,
    required this.alarm,
    required this.alarmDetail,
    required this.readingTime,
    required this.readingBy,
    required this.vitals,
    required this.exams,
    required this.noteMeta,
    required this.note,
    required this.dischargeKinds,
    required this.dischargeDate,
  });

  final List<(String, String)> admissionDetails;

  /// Antécédents et allergies du patient : nature, texte.
  final List<(String, String)> medicalHistory;
  final PatientEditInput? editInput;
  final List<PriorityLevel> priorityLevels;
  final String? priorityId;
  final bool canAddClinical;
  final List<ClinicalSection> clinicalSections;
  bool get canStartClinical => canAddClinical && clinicalSections.isNotEmpty;
  final List<ClinicalEntry> clinicalHistory;
  final List<ClinicalEntry> clinicalSummary;
  final List<ClinicalFollowupSheetData> clinicalSheets;
  final bool archived;
  final String patientId;
  final String admissionId;

  /// Le délai « non vu » est dépassé : l'alarme est affichée.
  final bool unseen;
  final String name;
  final String bed;
  final String service;
  final String fileNumber;
  final String priority;
  final PriorityTone tone;

  /// Âge et sexe, médecin.
  final List<String> tags;
  final String diagnosis;
  final Stay stay;
  final String alarm;
  final String alarmDetail;
  final String readingTime;
  final String readingBy;
  final List<VitalReading> vitals;

  /// Examen, précision, statut.
  final List<(String, String, String)> exams;
  final String noteMeta;
  final String note;
  final List<String> dischargeKinds;
  final String dischargeDate;

  @override
  List<Object?> get props => [
    archived,
    admissionDetails,
    medicalHistory,
    editInput,
    priorityLevels,
    priorityId,
    canAddClinical,
    clinicalSections,
    clinicalHistory,
    clinicalSummary,
    clinicalSheets,
    patientId,
    admissionId,
    unseen,
    name,
    bed,
    fileNumber,
    priority,
    tone,
    diagnosis,
    alarm,
    alarmDetail,
    readingTime,
    vitals,
    exams,
    note,
  ];
}

/// Ligne de la liste des patients hospitalisés.
class PatientRow extends Equatable {
  const PatientRow({
    required this.admissionId,
    required this.bed,
    required this.name,
    required this.priority,
    required this.tone,
    required this.diagnosis,
    required this.day,
    required this.temperature,
    this.feverish = false,
    this.priorityOrder = 0,
  });

  final String admissionId;
  final String bed;
  final String name;
  final String priority;
  final PriorityTone tone;
  final String diagnosis;
  final String day;
  final String temperature;

  /// Température hors norme (en rouge).
  final bool feverish;
  final int priorityOrder;

  static String _alphabeticalName(String name) {
    const accents = {
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'ç': 'c',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'î': 'i',
      'ï': 'i',
      'ô': 'o',
      'ö': 'o',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ÿ': 'y',
      'œ': 'oe',
      'æ': 'ae',
    };
    return name
        .trim()
        .toLowerCase()
        .split('')
        .map((c) => accents[c] ?? c)
        .join();
  }

  /// Priorités configurées décroissantes, puis nom alphabétique.
  static int compare(PatientRow a, PatientRow b) {
    final priority = b.priorityOrder.compareTo(a.priorityOrder);
    if (priority != 0) return priority;
    final name = _alphabeticalName(a.name).compareTo(_alphabeticalName(b.name));
    return name != 0 ? name : a.admissionId.compareTo(b.admissionId);
  }

  @override
  List<Object?> get props => [
    admissionId,
    bed,
    name,
    priority,
    tone,
    diagnosis,
    day,
    temperature,
    feverish,
    priorityOrder,
  ];
}

/// Séjour terminé (archives).
class ArchivedStay extends Equatable {
  const ArchivedStay(
    this.name,
    this.diagnosis,
    this.dates,
    this.length,
    this.outcome, {
    required this.admissionId,
  });

  final String name;
  final String diagnosis;
  final String dates;
  final String length;
  final String outcome;
  final String admissionId;

  @override
  List<Object?> get props => [admissionId, name, dates];
}

/// Nouvelle admission (formulaire prérempli).
class AdmissionDraft extends Equatable {
  const AdmissionDraft({
    this.serviceId = '',
    this.pediatric = false,
    required this.bedId,
    required this.bed,
    required this.bedPlace,
    required this.lastName,
    required this.firstName,
    required this.sexes,
    required this.sex,
    required this.age,
    required this.fileNumber,
    required this.reason,
    required this.levels,
    required this.level,
    required this.doctor,
  });

  final bool pediatric;
  final String serviceId;

  /// `null` : plus aucun lit libre dans le service.
  final String? bedId;

  final String bed;
  final String bedPlace;
  final String lastName;
  final String firstName;
  final List<String> sexes;
  final int sex;
  final String age;
  final String fileNumber;
  final String reason;
  final List<PriorityLevel> levels;
  final int level;
  final String doctor;

  @override
  List<Object?> get props => [
    serviceId,
    pediatric,
    bedId,
    bed,
    bedPlace,
    fileNumber,
    levels,
  ];
}

/// Tout ce qu'affichent les écrans des patients.
class PatientsData extends Equatable {
  const PatientsData({
    this.listTitle = 'Patients',
    this.transmissions = const [],
    this.services = const [],
    this.selectedService = '',
    this.showArchives = false,
    required this.service,
    required this.filters,
    required this.patients,
    required this.selected,
    required this.admission,
    required this.archiveCount,
    required this.archiveMonths,
    required this.archiveTitle,
    required this.archiveMeta,
    required this.archives,
  });

  final List<(String, String)> services;
  final String selectedService;
  final bool showArchives;
  final String listTitle;
  final String service;

  /// Filtres de la liste (nombre facultatif).
  final List<(String, int?)> filters;
  final List<PatientRow> patients;
  final List<PatientTransmission> transmissions;

  /// Fiche ouverte ; `null` si le service n'a aucun patient.
  final PatientFile? selected;
  final AdmissionDraft admission;
  final int archiveCount;
  final List<String> archiveMonths;
  final String archiveTitle;
  final String archiveMeta;
  final List<ArchivedStay> archives;

  @override
  List<Object?> get props => [
    services,
    selectedService,
    showArchives,
    listTitle,
    service,
    filters,
    patients,
    transmissions,
    selected,
    admission,
    archives,
  ];
}

/// Admission saisie dans le formulaire.
class NewAdmission extends Equatable {
  const NewAdmission({
    required this.lastName,
    required this.firstName,
    required this.sex,
    required this.age,
    required this.reason,
    required this.history,
    required this.contactPhone,
    required this.levelIndex,
    this.plannedDischargeAt,
    this.birthDate,
    this.pediatric,
  });

  final DateTime? birthDate;
  final PediatricAdmission? pediatric;
  final String lastName;
  final String firstName;

  /// Indice dans [AdmissionDraft.sexes].
  final int sex;

  /// Âge en années, tel que tapé.
  final String age;
  final String reason;

  /// Antécédents et allergies (texte libre, facultatif).
  final String history;
  final String? contactPhone;
  final int levelIndex;
  final DateTime? plannedDischargeAt;

  @override
  bool? get stringify => false;

  @override
  List<Object?> get props => [
    lastName,
    firstName,
    sex,
    age,
    reason,
    history,
    contactPhone,
    levelIndex,
    plannedDischargeAt,
    birthDate,
    pediatric,
  ];
}

/// Note ou tâche rattachée au séjour affiché dans la liste des patients.
class PatientTransmission extends Equatable {
  const PatientTransmission({
    required this.patient,
    required this.text,
    required this.meta,
    required this.isTask,
    this.done = false,
  });
  final PatientRow patient;
  final String text;
  final String meta;
  final bool isTask;
  final bool done;
  @override
  List<Object?> get props => [patient, text, meta, isTask, done];
}

/// Identité et motif modifiables sans créer un nouveau séjour.
class PatientEditInput extends Equatable {
  const PatientEditInput({
    this.allowUnknownSex = false,
    required this.admissionId,
    required this.lastName,
    required this.firstName,
    required this.sex,
    required this.age,
    required this.contactPhone,
    required this.reason,
    this.history,
  });
  final bool allowUnknownSex;
  final String admissionId;
  final String lastName;
  final String firstName;
  final int sex;
  final String age;
  final String? contactPhone;
  final String reason;

  /// Antécédents et allergies. Nul : laissés tels quels.
  final String? history;
  @override
  bool? get stringify => false;
  @override
  List<Object?> get props => [
    allowUnknownSex,
    admissionId,
    lastName,
    firstName,
    sex,
    age,
    contactPhone,
    reason,
    history,
  ];
}
