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
  List<Object?> get props => [author, time, text];
}

/// Tâche de surveillance à heure fixe.
class CareTask extends Equatable {
  const CareTask(
    this.title,
    this.detail,
    this.time, {
    this.late = false,
    this.done = false,
  });

  final String title;

  /// Lit et patient (ou auteur pour une tâche faite).
  final String detail;
  final String time;
  final bool late;
  final bool done;

  @override
  List<Object?> get props => [title, detail, time, done];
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
  List<Object?> get props => [bed, patient];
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
    required this.doneCount,
    required this.recentDone,
    required this.relayTitle,
    required this.relayShift,
    required this.relayIntro,
    required this.relayCount,
    required this.relayTotal,
    required this.relay,
    required this.taskTimes,
    required this.taskTime,
    required this.recipients,
  });

  /// « Mbala Kevin · A3 ».
  final String patient;
  final String shift;
  final String shiftDate;
  final String service;
  final List<HandoverNote> notes;
  final List<CareTask> todo;
  final int doneCount;
  final List<CareTask> recentDone;
  final String relayTitle;
  final String relayShift;
  final String relayIntro;
  final int relayCount;
  final int relayTotal;
  final List<RelayEntry> relay;
  final List<String> taskTimes;
  final int taskTime;
  final List<String> recipients;

  @override
  List<Object?> get props => [patient, notes, todo, relay];
}
