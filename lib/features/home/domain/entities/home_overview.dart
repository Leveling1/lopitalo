import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Raison pour laquelle un patient est à voir.
enum TodoReason { notSeen, temperature, result }

/// Alarme en tête de l'accueil.
class HomeAlarm extends Equatable {
  const HomeAlarm({
    required this.title,
    required this.subtitle,
    this.patientId,
    this.admissionId,
    this.exam = false,
  });

  final String title;
  final String subtitle;
  final String? patientId;
  final String? admissionId;

  /// Examen urgent non reçu (sinon : patient non vu).
  final bool exam;

  @override
  List<Object?> get props => [title, subtitle, patientId, exam];
}

/// Patient à voir maintenant, avec la raison écrite.
class HomeTodo extends Equatable {
  const HomeTodo({
    required this.bed,
    required this.patient,
    required this.priority,
    required this.tone,
    required this.reason,
    required this.reasonKind,
    this.alert = false,
    this.patientId,
    this.admissionId,
  });

  final String bed;
  final String patient;
  final String priority;
  final PriorityTone tone;
  final String reason;
  final TodoReason reasonKind;

  /// Raison écrite en rouge.
  final bool alert;

  final String? patientId;
  final String? admissionId;

  @override
  List<Object?> get props => [
    bed,
    patient,
    priority,
    tone,
    reason,
    reasonKind,
    alert,
  ];
}

/// Un chiffre et son libellé.
class HomeFigure extends Equatable {
  const HomeFigure(this.value, this.label, {this.alert = false});

  final String value;
  final String label;
  final bool alert;

  @override
  List<Object?> get props => [value, label, alert];
}

/// Soin à faire avant la relève.
class HomeTask extends Equatable {
  const HomeTask(this.title, this.detail, {this.id = ''});

  final String id;
  final String title;
  final String detail;

  @override
  List<Object?> get props => [id, title, detail];
}

/// Demande d'examen dans la file du laboratoire.
class QueueEntry extends Equatable {
  const QueueEntry({
    required this.requestId,
    required this.exam,
    required this.where,
    required this.wait,
    required this.step,
    this.urgent = false,
  });

  final String requestId;
  final String exam;
  final String where;
  final String wait;
  final String step;
  final bool urgent;

  @override
  List<Object?> get props => [requestId, exam, where, wait, step, urgent];
}

/// Occupation d'un service.
class ServiceOccupancy extends Equatable {
  const ServiceOccupancy(
    this.name,
    this.occupied,
    this.total, {
    this.unitId = '',
  });

  final String unitId;

  final String name;
  final int occupied;
  final int total;

  int get free => total - occupied;

  double get ratio => total == 0 ? 0 : occupied / total;

  @override
  List<Object?> get props => [unitId, name, occupied, total];
}

/// Alerte en cours (tableau de la direction).
class OpenAlert extends Equatable {
  const OpenAlert(this.bed, this.patient, this.service, this.alert, this.since);

  final String bed;
  final String patient;
  final String service;
  final String alert;
  final String since;

  @override
  List<Object?> get props => [bed, patient, service, alert, since];
}

/// Admissions et sorties par jour.
class DailyFlow extends Equatable {
  const DailyFlow({
    required this.days,
    required this.admissions,
    required this.discharges,
    required this.summary,
  });

  /// Libellé de chaque jour (vide : pas de libellé sous la barre).
  final List<String> days;
  final List<int> admissions;
  final List<int> discharges;
  final String summary;

  @override
  List<Object?> get props => [days, admissions, discharges];
}

/// Tout ce qu'affiche l'accueil, selon l'espace de travail.
class HomeOverview extends Equatable {
  const HomeOverview({
    this.alarm,
    required this.todos,
    required this.serviceFigures,
    required this.tasksDeadline,
    required this.tasks,
    required this.labReminder,
    required this.urgentQueue,
    required this.pendingQueue,
    required this.inProgressCount,
    required this.directionFigures,
    required this.occupancy,
    required this.todayFigures,
    required this.kpis,
    required this.flow,
    required this.openAlerts,
  });

  final HomeAlarm? alarm;
  final List<HomeTodo> todos;
  final List<HomeFigure> serviceFigures;
  final String tasksDeadline;
  final List<HomeTask> tasks;

  final String labReminder;
  final List<QueueEntry> urgentQueue;
  final List<QueueEntry> pendingQueue;
  final int inProgressCount;

  final List<HomeFigure> directionFigures;
  final List<ServiceOccupancy> occupancy;
  final List<HomeFigure> todayFigures;

  /// Chiffres clés de l'ordinateur ; le détail (« sur 70 ») suit la valeur.
  final List<(HomeFigure, String?)> kpis;
  final DailyFlow flow;
  final List<OpenAlert> openAlerts;

  @override
  List<Object?> get props => [
    alarm,
    todos,
    serviceFigures,
    tasks,
    urgentQueue,
    pendingQueue,
    directionFigures,
    occupancy,
    todayFigures,
    flow,
    openAlerts,
  ];
}
