import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Type d'alerte ; il décide de l'icône.
enum AlertKind { notSeen, urgentExam, result, dischargeOverdue, reminder }

/// Alerte à traiter.
class AlertItem extends Equatable {
  const AlertItem({
    this.id = '',
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.triggeredAt,
    required this.patient,
    required this.bed,
    required this.duration,
    required this.notified,
    this.urgent = false,
    this.patientId,
    this.admissionId,
    this.refId,
  });

  /// Clé stable : le type et ce qui l'a déclenchée (`unseen:<séjour>`…).
  final String id;
  final AlertKind kind;
  final String title;

  /// Qui et depuis quand (liste).
  final String subtitle;
  final String time;

  /// Instant complet du déclenchement, utilisé pour le tri.
  final DateTime triggeredAt;
  final String patient;
  final String bed;

  /// Durée écoulée (« 4 h 10 », « — »).
  final String duration;
  final String notified;
  final bool urgent;
  final String? patientId;
  final String? admissionId;

  /// Demande d'examen, résultat ou rappel à l'origine de l'alerte.
  final String? refId;

  /// Alarme en haut de l'écran : « A3 · Prioritaire non vu ».
  String get headsUpTitle => bed.isEmpty ? title : '$bed · $title';

  /// « Mbala Kevin · depuis 2 h 00 ».
  String get headsUpDetail =>
      duration == '—' ? patient : '$patient · depuis $duration';

  @override
  List<Object?> get props => [
    id,
    kind,
    title,
    subtitle,
    time,
    triggeredAt,
    duration,
    urgent,
  ];
}

/// Réglage d'une alerte ; [locked] : ne peut pas être coupée.
class AlertSetting extends Equatable {
  const AlertSetting(
    this.label,
    this.detail, {
    this.id = '',
    this.value = true,
    this.locked = false,
    this.deviceLocal = false,
  });

  /// Identifiant de règle (`alert_rules.id`) ou clé de préférence de l'appareil.
  final String id;
  final String label;
  final String? detail;
  final bool value;
  final bool locked;

  /// Préférence commune aux comptes de ce téléphone, jamais synchronisée.
  final bool deviceLocal;

  @override
  List<Object?> get props => [id, label, value, locked, deviceLocal];
}

/// Détail d'une alerte : tout son contexte.
class AlertDetailInfo extends Equatable {
  const AlertDetailInfo({
    required this.alert,
    required this.patient,
    required this.priority,
    required this.tone,
    required this.facts,
  });

  final AlertItem alert;

  /// « Mbala Kevin · A3 ».
  final String patient;
  final String priority;
  final PriorityTone tone;

  /// (libellé, valeur) : dernière visite, seuil, prévenus…
  final List<(String, String)> facts;

  @override
  List<Object?> get props => [alert, patient, priority, tone, facts];
}

/// Examen urgent pas encore reçu au laboratoire.
class ExamReminder extends Equatable {
  const ExamReminder({
    required this.alertId,
    required this.requestId,
    required this.wait,
    required this.exam,
    required this.place,
    required this.detail,
  });

  final String alertId;
  final String requestId;
  final String wait;
  final String exam;

  /// « Chirurgie · A3 · Mbala Kevin ».
  final String place;

  /// « Demandé à 13:25 · rappel n° 4 ».
  final String detail;

  String get kind => 'Examen urgent non reçu';

  @override
  List<Object?> get props => [alertId, requestId, wait, detail];
}

/// Patient hospitalisé proposé lors de la création d'un rappel.
class ReminderPatient extends Equatable {
  const ReminderPatient(this.patientId, this.admissionId, this.label);
  final String patientId;
  final String admissionId;
  final String label;
  @override
  List<Object?> get props => [patientId, admissionId, label];
}

/// Tout ce qu'affichent les écrans des alertes.
class AlertsData extends Equatable {
  const AlertsData({
    required this.service,
    required this.tabs,
    required this.alerts,
    required this.handled,
    required this.tableFilters,
    required this.newPatient,
    required this.newWhen,
    required this.newWhenTimes,
    required this.newRepeat,
    required this.newFor,
    required this.settings,
    required this.soundSettings,
    this.reminderPatients = const [],
    this.openAdmissionId,
    this.detail,
    this.examReminder,
  });

  final String service;

  /// « À traiter · 4 », « Traitées ».
  final List<String> tabs;

  /// Alertes à traiter, la plus urgente d'abord.
  final List<AlertItem> alerts;

  /// Alertes traitées aujourd'hui sur ce téléphone.
  final List<AlertItem> handled;
  final List<String> tableFilters;

  /// Alerte choisie (ou la plus urgente).
  final AlertDetailInfo? detail;

  /// Examen urgent choisi (ou le plus ancien).
  final ExamReminder? examReminder;

  /// Patient du nouveau rappel : le dossier ouvert.
  final String newPatient;
  final List<ReminderPatient> reminderPatients;
  final String? openAdmissionId;
  final List<String> newWhen;

  /// Heure de chaque choix de [newWhen].
  final List<DateTime> newWhenTimes;
  final List<String> newRepeat;
  final List<String> newFor;
  final List<AlertSetting> settings;
  final List<AlertSetting> soundSettings;

  @override
  List<Object?> get props => [
    service,
    alerts,
    handled,
    detail,
    examReminder,
    newPatient,
    reminderPatients,
    openAdmissionId,
    newWhenTimes,
    settings,
    soundSettings,
  ];
}
