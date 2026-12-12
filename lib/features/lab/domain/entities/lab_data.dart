import 'package:equatable/equatable.dart';

/// Examen du catalogue du laboratoire de l'établissement.
class CatalogExam extends Equatable {
  const CatalogExam(this.name, {this.selected = false});

  final String name;
  final bool selected;

  @override
  List<Object?> get props => [name, selected];
}

/// Demande suivie côté service : étapes (libellé, franchie ou non).
class ExamTrack extends Equatable {
  const ExamTrack(this.name, this.steps, {this.urgent = false});

  final String name;
  final List<(String, bool)> steps;
  final bool urgent;

  @override
  List<Object?> get props => [name, steps];
}

/// Demande dans la file du laboratoire.
class LabRequest extends Equatable {
  const LabRequest({
    required this.exam,
    required this.patient,
    required this.place,
    required this.requested,
    required this.wait,
    required this.state,
    required this.step,
    this.urgent = false,
  });

  final String exam;
  final String patient;

  /// Service et lit.
  final String place;
  final String requested;
  final String wait;

  /// État court (tableau) et étape détaillée (liste).
  final String state;
  final String step;
  final bool urgent;

  @override
  List<Object?> get props => [exam, patient, wait];
}

/// Paramètre d'un résultat : valeur, norme, interprétation, évolution.
class ResultParam extends Equatable {
  const ResultParam({
    required this.name,
    required this.value,
    required this.unit,
    required this.normal,
    required this.hint,
    required this.history,
    required this.normalLow,
    required this.normalHigh,
    required this.min,
    required this.max,
    this.alert = false,
  });

  final String name;
  final String value;
  final String unit;

  /// Plage normale écrite (« 12–16 »).
  final String normal;

  /// Interprétation sous le champ (« Basse · normale 12–16 »).
  final String hint;
  final List<double> history;
  final double normalLow;
  final double normalHigh;
  final double min;
  final double max;
  final bool alert;

  @override
  List<Object?> get props => [name, value];
}

/// Tout ce qu'affichent les écrans du laboratoire.
class LabData extends Equatable {
  const LabData({
    required this.patient,
    required this.catalog,
    required this.urgentHint,
    required this.newResult,
    required this.newResultFlags,
    required this.tracks,
    required this.queueSubtitle,
    required this.queueTabs,
    required this.queueTabsShort,
    required this.queueFilters,
    required this.queue,
    required this.urgentQueue,
    required this.reminder,
    required this.reminderShort,
    required this.reminderDetail,
    required this.resultExam,
    required this.entrySubtitle,
    required this.resultPatient,
    required this.resultPlace,
    required this.resultDate,
    required this.resultAlarm,
    required this.resultValidatedBy,
    required this.resultNote,
    required this.params,
  });

  /// « Mbala Kevin · A3 ».
  final String patient;
  final List<CatalogExam> catalog;
  final String urgentHint;
  final String newResult;

  /// Valeurs hors norme (« Hb 11,2 », « bas »).
  final List<(String, String)> newResultFlags;
  final List<ExamTrack> tracks;
  final String queueSubtitle;
  final List<String> queueTabs;
  final List<String> queueTabsShort;
  final List<String> queueFilters;
  final List<LabRequest> queue;

  /// Demandes urgentes, déjà triées par attente.
  final List<LabRequest> urgentQueue;
  final String reminder;
  final String reminderShort;
  final String reminderDetail;
  final String resultExam;

  /// « Hémogramme · A3 · Mbala Kevin ».
  final String entrySubtitle;
  final String resultPatient;
  final String resultPlace;
  final String resultDate;
  final String resultAlarm;
  final String resultValidatedBy;
  final String resultNote;
  final List<ResultParam> params;

  @override
  List<Object?> get props => [patient, catalog, queue, params];
}
