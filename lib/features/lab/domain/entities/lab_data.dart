import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/clinical/vital_flags.dart';

/// Examen du catalogue du laboratoire de l'établissement.
class CatalogExam extends Equatable {
  const CatalogExam(this.name, {this.id = '', this.selected = false});

  final String id;
  final String name;
  final bool selected;

  @override
  List<Object?> get props => [id, name, selected];
}

/// Demande en cours d'un patient : demandé → reçu → résultat.
class ExamTrack extends Equatable {
  const ExamTrack(
    this.name,
    this.steps, {
    this.urgent = false,
    this.requestId = '',
  });

  final String name;
  final List<(String, bool)> steps;
  final String requestId;
  final bool urgent;

  @override
  List<Object?> get props => [name, steps, urgent, requestId];
}

/// Filtres de la file du laboratoire.
enum LabQueueFilter { all, urgent, toReceive, inProgress }

/// Une demande dans la file du laboratoire.
class LabRequest extends Equatable {
  const LabRequest({
    this.id = '',
    required this.exam,
    required this.patient,
    required this.place,
    required this.requested,
    required this.wait,
    required this.state,
    required this.step,
    this.urgent = false,
  });

  final String id;
  final String exam;
  final String patient;

  /// « Chirurgie · A3 ».
  final String place;
  final String requested;
  final String wait;

  /// « À recevoir », « Reçu »…
  final String state;
  final String step;
  final bool urgent;

  @override
  List<Object?> get props => [id, exam, patient, wait, state, step, urgent];
}

/// Paramètre d'un résultat : valeur, norme et dernières valeurs.
class ResultParam extends Equatable {
  const ResultParam({
    this.id = '',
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
    this.numeric = true,
    this.range = const VitalRange(),
  });

  /// Identifiant du paramètre (`exam_parameters.id`).
  final String id;
  final String name;
  final String value;
  final String unit;

  /// « 12–16 ».
  final String normal;

  /// « Basse · normale 12–16 ».
  final String hint;
  final List<double> history;
  final double normalLow;
  final double normalHigh;
  final double min;
  final double max;
  final bool alert;

  /// Valeur chiffrée (sinon un texte : « Positif »…).
  final bool numeric;
  final VitalRange range;

  ResultParam withValue(String value, {required String hint, bool? alert}) =>
      ResultParam(
        id: id,
        name: name,
        value: value,
        unit: unit,
        normal: normal,
        hint: hint,
        history: history,
        normalLow: normalLow,
        normalHigh: normalHigh,
        min: min,
        max: max,
        alert: alert ?? false,
        numeric: numeric,
        range: range,
      );

  @override
  List<Object?> get props => [id, name, value, hint, alert, history];
}

/// Demande en cours de saisie au laboratoire.
class LabEntry extends Equatable {
  const LabEntry({
    required this.requestId,
    required this.exam,
    required this.patient,
    required this.place,
    required this.received,
    required this.params,
  });

  final String requestId;
  final String exam;
  final String patient;
  final String place;

  /// L'échantillon est arrivé au laboratoire.
  final bool received;
  final List<ResultParam> params;

  /// « Hémogramme · A3 · Mbala Kevin ».
  String get subtitle => '$exam · $place · $patient';

  LabEntry withParams(List<ResultParam> params) => LabEntry(
    requestId: requestId,
    exam: exam,
    patient: patient,
    place: place,
    received: received,
    params: params,
  );

  @override
  List<Object?> get props => [requestId, received, params];
}

/// Dernier résultat d'un patient.
class LabResult extends Equatable {
  const LabResult({
    required this.id,
    required this.exam,
    required this.date,
    required this.alarm,
    this.text = '',
    required this.validatedBy,
    required this.note,
    required this.flags,
    required this.params,
  });

  final String id;
  final String exam;
  final String date;

  /// « 2 valeurs hors norme ».
  final String alarm;
  final String validatedBy;
  final String text;
  final String note;

  /// Valeurs hors norme (« Hémoglobine 11,2 », « bas »).
  final List<(String, String)> flags;
  final List<ResultParam> params;

  @override
  List<Object?> get props => [id, params, text];
}

/// Tout ce qu'affichent les écrans du laboratoire.
class LabData extends Equatable {
  const LabData({
    required this.patient,
    required this.catalog,
    required this.urgentHint,
    required this.tracks,
    required this.queueSubtitle,
    required this.queueTabs,
    required this.queueTabsShort,
    required this.queueFilters,
    required this.queues,
    required this.reminder,
    required this.reminderShort,
    required this.reminderDetail,
    this.canRespond = false,
    this.result,
    this.entry,
  });

  /// « Mbala Kevin · A3 » ; vide si aucun dossier n'est ouvert.
  final String patient;
  final bool canRespond;
  final List<CatalogExam> catalog;
  final String urgentHint;

  /// Demandes en cours du patient ouvert.
  final List<ExamTrack> tracks;

  /// Dernier résultat du patient ouvert.
  final LabResult? result;
  final String queueSubtitle;

  /// Onglets du téléphone : urgent, à recevoir, en cours.
  final List<String> queueTabs;

  /// Onglets de la tablette : urgent, à recevoir.
  final List<String> queueTabsShort;

  /// Filtres de l'ordinateur : toutes, urgentes, à recevoir, en cours.
  final List<String> queueFilters;

  /// File du laboratoire, déjà triée, pour chaque filtre.
  final Map<LabQueueFilter, List<LabRequest>> queues;
  final String reminder;
  final String reminderShort;
  final String reminderDetail;

  /// Demande choisie dans la file, à saisir.
  final LabEntry? entry;

  bool get hasPatient => patient.isNotEmpty;

  List<LabRequest> queue(LabQueueFilter filter) => queues[filter] ?? const [];

  LabData withEntry(LabEntry? entry) => LabData(
    patient: patient,
    canRespond: canRespond,
    catalog: catalog,
    urgentHint: urgentHint,
    tracks: tracks,
    result: result,
    queueSubtitle: queueSubtitle,
    queueTabs: queueTabs,
    queueTabsShort: queueTabsShort,
    queueFilters: queueFilters,
    queues: queues,
    reminder: reminder,
    reminderShort: reminderShort,
    reminderDetail: reminderDetail,
    entry: entry,
  );

  @override
  List<Object?> get props => [
    patient,
    catalog,
    canRespond,
    tracks,
    result,
    queueSubtitle,
    queues,
    reminder,
    entry,
  ];
}
