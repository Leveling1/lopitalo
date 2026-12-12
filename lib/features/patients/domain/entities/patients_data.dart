import 'package:equatable/equatable.dart';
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
  const PriorityLevel(this.label, this.tone, this.alarm);

  final String label;
  final PriorityTone tone;
  final String alarm;

  @override
  List<Object?> get props => [label, tone, alarm];
}

/// Séjour : dates et événements de la frise.
class Stay extends Equatable {
  const Stay({
    required this.start,
    required this.end,
    required this.days,
    required this.today,
    required this.todayLabel,
    required this.events,
  });

  final String start;
  final String end;
  final int days;
  final double today;
  final String todayLabel;
  final List<(double, String)> events;

  @override
  List<Object?> get props => [start, end, days, today];
}

/// Fiche d'un patient hospitalisé.
class PatientFile extends Equatable {
  const PatientFile({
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
  List<Object?> get props => [name, bed, fileNumber, vitals];
}

/// Ligne de la liste des patients hospitalisés.
class PatientRow extends Equatable {
  const PatientRow({
    required this.bed,
    required this.name,
    required this.priority,
    required this.tone,
    required this.diagnosis,
    required this.day,
    required this.temperature,
    this.feverish = false,
  });

  final String bed;
  final String name;
  final String priority;
  final PriorityTone tone;
  final String diagnosis;
  final String day;
  final String temperature;

  /// Température hors norme (en rouge).
  final bool feverish;

  @override
  List<Object?> get props => [bed, name, temperature];
}

/// Séjour terminé (archives).
class ArchivedStay extends Equatable {
  const ArchivedStay(
    this.name,
    this.diagnosis,
    this.dates,
    this.length,
    this.outcome,
  );

  final String name;
  final String diagnosis;
  final String dates;
  final String length;
  final String outcome;

  @override
  List<Object?> get props => [name, dates];
}

/// Nouvelle admission (formulaire prérempli).
class AdmissionDraft extends Equatable {
  const AdmissionDraft({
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
    required this.stayOptions,
    required this.stayOption,
    required this.stayHint,
  });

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
  final List<String> stayOptions;
  final int stayOption;
  final String stayHint;

  @override
  List<Object?> get props => [bed, lastName, firstName];
}

/// Tout ce qu'affichent les écrans des patients.
class PatientsData extends Equatable {
  const PatientsData({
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

  final String service;

  /// Filtres de la liste (nombre facultatif).
  final List<(String, int?)> filters;
  final List<PatientRow> patients;
  final PatientFile selected;
  final AdmissionDraft admission;
  final int archiveCount;
  final List<String> archiveMonths;
  final String archiveTitle;
  final String archiveMeta;
  final List<ArchivedStay> archives;

  @override
  List<Object?> get props => [service, patients, selected, archives];
}
