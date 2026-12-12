import 'package:equatable/equatable.dart';

/// Une constante et sa série de mesures, avec ce qu'il faut pour la tracer.
class VitalSeries extends Equatable {
  const VitalSeries({
    required this.name,
    required this.shortName,
    required this.unit,
    required this.range,
    required this.min,
    required this.max,
    required this.normalLow,
    required this.normalHigh,
    required this.ticks,
    required this.sheetTicks,
    this.values,
    this.pressures,
    this.threshold,
    this.thresholdLabel,
    this.sheetThresholdLabel,
    this.decimals = 0,
    this.note,
  });

  final String name;

  /// Nom court de la puce (« SpO₂ »).
  final String shortName;
  final String unit;

  /// Unité et plage normale, sur la feuille de surveillance.
  final String range;
  final double min;
  final double max;
  final double normalLow;
  final double normalHigh;
  final List<double> ticks;
  final List<double> sheetTicks;
  final List<double>? values;

  /// Tension : (systolique, diastolique).
  final List<(int, int)>? pressures;
  final double? threshold;
  final String? thresholdLabel;
  final String? sheetThresholdLabel;
  final int decimals;

  /// Légende sous la courbe.
  final String? note;

  @override
  List<Object?> get props => [name, values, pressures];
}

/// Champ de saisie d'une constante.
class VitalInputField extends Equatable {
  const VitalInputField(
    this.label,
    this.value,
    this.unit, {
    this.hint,
    this.alert = false,
  });

  final String label;

  /// Vide : pas encore saisie.
  final String value;
  final String unit;
  final String? hint;
  final bool alert;

  @override
  List<Object?> get props => [label, value];
}

/// Ligne de l'historique : heure, auteur, valeurs (hors norme ou non).
class ReadingEntry extends Equatable {
  const ReadingEntry(this.time, this.author, this.values);

  final String time;
  final String author;
  final List<(String, bool)> values;

  @override
  List<Object?> get props => [time, author];
}

/// Tout ce qu'affichent les écrans des signes vitaux.
class VitalsData extends Equatable {
  const VitalsData({
    required this.patient,
    required this.readingTime,
    required this.series,
    required this.xLabels,
    required this.sheetXLabels,
    required this.times,
    required this.periods,
    required this.inputs,
    required this.pain,
    required this.lastPressure,
    required this.lastPressureFlag,
    required this.readingCount,
    required this.history,
    required this.tableRows,
  });

  /// « Mbala Kevin · A3 ».
  final String patient;
  final String readingTime;

  /// Température, pouls, tension, SpO₂, fréquence respiratoire.
  final List<VitalSeries> series;
  final List<String> xLabels;
  final List<String> sheetXLabels;

  /// Heure complète de chaque mesure (tableaux).
  final List<String> times;
  final List<String> periods;

  /// Température, pouls, tension, SpO₂, fréquence respiratoire.
  final List<VitalInputField> inputs;
  final int pain;
  final String lastPressure;
  final String lastPressureFlag;
  final int readingCount;
  final List<ReadingEntry> history;

  /// Tableau des valeurs, du plus récent au plus ancien : heure, puis
  /// °C, pouls, tension, SpO₂, fréquence respiratoire (hors norme ou non).
  final List<(String, List<(String, bool)>)> tableRows;

  @override
  List<Object?> get props => [patient, series, history];
}
