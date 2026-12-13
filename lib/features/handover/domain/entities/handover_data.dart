import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Note de transmission ; [task] : heure de la tâche qu'elle a créée.
class HandoverNote extends Equatable {
  const HandoverNote(
    this.initials,
    this.author,
    this.time,
    this.text, {
    this.task,
  });

  final String initials;
  final String author;
  final String time;
  final String text;
  final String? task;

  @override
  List<Object?> get props => [author, time, text, task];
}

/// Tâche de surveillance à heure fixe.
class CareTask extends Equatable {
  const CareTask(
    this.title,
    this.detail,
    this.time, {
    this.id = '',
    this.patientId = '',
    this.admissionId,
    this.late = false,
    this.done = false,
  });

  final String id;
  final String patientId;
  final String? admissionId;
  final String title;

  /// Lit et patient (ou auteur pour une tâche faite).
  final String detail;
  final String time;
  final bool late;
  final bool done;

  @override
  List<Object?> get props => [id, title, detail, time, late, done];
}

/// Patient signalé dans la relève de garde.
class RelayEntry extends Equatable {
  const RelayEntry(this.bed, this.patient, this.priority, this.tone, this.text);

  final String bed;
  final String patient;
  final String priority;
  final PriorityTone tone;
  final String text;

  @override
  List<Object?> get props => [bed, patient, priority, text];
}

/// Tout ce qu'affichent les écrans des transmissions.
class HandoverData extends Equatable {
  const HandoverData({
    required this.patient,
    required this.shift,
    required this.shiftDate,
    required this.service,
    required this.notes,
    required this.todo,
    required this.recentDone,
    required this.relayTitle,
    required this.relayShift,
    required this.relayIntro,
    required this.relayCount,
    required this.relayTotal,
    required this.relay,
    required this.taskTimes,
    required this.taskTime,
    this.taskDueTimes = const [],
    required this.recipients,
  });

  /// « Mbala Kevin · A3 ».
  final String patient;
  final String shift;
  final String shiftDate;
  final String service;
  final List<HandoverNote> notes;
  final List<CareTask> todo;

  /// Tâches faites pendant la garde, la plus récente d'abord.
  final List<CareTask> recentDone;
  int get doneCount => recentDone.length;

  /// Les trois dernières tâches faites.
  List<CareTask> get latestDone => recentDone.take(3).toList();
  final String relayTitle;
  final String relayShift;
  final String relayIntro;
  final int relayCount;
  final int relayTotal;
  final List<RelayEntry> relay;
  final List<String> taskTimes;
  final int taskTime;

  /// Heure de chaque choix de [taskTimes].
  final List<DateTime> taskDueTimes;

  /// « Équipe de garde », « Moi ».
  final List<String> recipients;

  bool get hasPatient => patient.isNotEmpty;

  @override
  List<Object?> get props => [
    patient,
    shift,
    service,
    notes,
    todo,
    recentDone,
    relay,
    taskDueTimes,
  ];
}
