import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Type d'alerte ; il décide de l'icône.
enum AlertKind { notSeen, urgentExam, result, dischargeOverdue, reminder }

/// Alerte à traiter.
class AlertItem extends Equatable {
  const AlertItem({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.patient,
    required this.bed,
    required this.duration,
    required this.notified,
    this.urgent = false,
  });

  final AlertKind kind;
  final String title;

  /// Qui et depuis quand (liste).
  final String subtitle;
  final String time;
  final String patient;
  final String bed;

  /// Durée écoulée (« 4 h 10 », « — »).
  final String duration;
  final String notified;
  final bool urgent;

  @override
  List<Object?> get props => [kind, title, patient, time];
}

/// Réglage d'une alerte ; [locked] : ne peut pas être coupée.
class AlertSetting extends Equatable {
  const AlertSetting(
    this.label,
    this.detail, {
    this.value = true,
    this.locked = false,
  });

  final String label;
  final String? detail;
  final bool value;
  final bool locked;

  @override
  List<Object?> get props => [label, value];
}

/// Tout ce qu'affichent les écrans des alertes.
class AlertsData extends Equatable {
  const AlertsData({
    required this.service,
    required this.tabs,
    required this.alerts,
    required this.tableFilters,
    required this.table,
    required this.detailTitle,
    required this.detailPatient,
    required this.detailPriority,
    required this.detailTone,
    required this.detailLastVisit,
    required this.detailThreshold,
    required this.detailNotified,
    required this.headsUpTitle,
    required this.headsUpDetail,
    required this.reminderKind,
    required this.reminderWait,
    required this.reminderExam,
    required this.reminderPlace,
    required this.reminderDetail,
    required this.newText,
    required this.newPatient,
    required this.newWhen,
    required this.newRepeat,
    required this.newFor,
    required this.settings,
    required this.soundSettings,
  });

  final String service;
  final List<String> tabs;

  /// Alertes à traiter (téléphone, tablette).
  final List<AlertItem> alerts;
  final List<String> tableFilters;

  /// Toutes les alertes du service (ordinateur).
  final List<AlertItem> table;
  final String detailTitle;
  final String detailPatient;
  final String detailPriority;
  final PriorityTone detailTone;
  final String detailLastVisit;
  final String detailThreshold;
  final String detailNotified;
  final String headsUpTitle;
  final String headsUpDetail;
  final String reminderKind;
  final String reminderWait;
  final String reminderExam;
  final String reminderPlace;
  final String reminderDetail;
  final String newText;
  final String newPatient;
  final List<String> newWhen;
  final List<String> newRepeat;
  final List<String> newFor;
  final List<AlertSetting> settings;
  final List<AlertSetting> soundSettings;

  @override
  List<Object?> get props => [service, alerts, table, settings];
}
