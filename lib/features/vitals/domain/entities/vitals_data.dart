import 'package:lopitalo/core/clinical/vital_flags.dart';
import 'package:equatable/equatable.dart';

/// Une constante et sa série de mesures, avec ce qu'il faut pour la tracer.
class VitalSeries extends Equatable {
  const VitalSeries({
    this.code = '',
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
    this.measuredTimes,
  });

  /// Code du paramètre (`temp`, `bp`…).
  final String code;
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

  /// Après un changement d’unité, seuls les instants mesurés dans cette
  /// unité sont tracés.
  final List<String>? measuredTimes;

  /// Tension : (systolique, diastolique).
  final List<(int, int)>? pressures;
  final double? threshold;
  final String? thresholdLabel;
  final String? sheetThresholdLabel;
  final int decimals;

  /// Légende sous la courbe.
  final String? note;

  @override
  List<Object?> get props => [
    code,
    name,
    shortName,
    unit,
    values,
    pressures,
    min,
    max,
    measuredTimes,
  ];
}

/// Champ de saisie d'une constante.
class VitalInputField extends Equatable {
  const VitalInputField(
    this.label,
    this.value,
    this.unit, {
    this.code = '',
    this.pair = false,
    this.decimals = 0,
    this.range = const VitalRange(),
    this.hint,
    this.placeholder = '—',
    this.alert = false,
  });

  final String label;

  /// Vide : pas encore saisie.
  final String value;
  final String unit;

  /// Dernière valeur connue, affichée sans être saisie.
  final String placeholder;
  final String? hint;
  final bool alert;

  @override
  List<Object?> get props => [code, label, value, hint, alert, placeholder];

  /// Code du paramètre.
  final String code;

  /// Deux valeurs (tension : systolique / diastolique).
  final bool pair;

  /// Textes des deux pressions, y compris pendant une saisie incomplète.
  String get systolic => value.split('/').first.trim();
  String get diastolic {
    final parts = value.split('/');
    return parts.length > 1 ? parts[1].trim() : '';
  }

  String get systolicPlaceholder => placeholder.split('/').first.trim();
  String get diastolicPlaceholder {
    final parts = placeholder.split('/');
    return parts.length > 1 ? parts[1].trim() : '—';
  }

  final int decimals;

  /// Normes du patient pour ce paramètre.
  final VitalRange range;

  /// Même champ, avec une autre saisie et son interprétation.
  VitalInputField withValue(String value, {String? hint, bool alert = false}) =>
      VitalInputField(
        label,
        value,
        unit,
        code: code,
        pair: pair,
        decimals: decimals,
        range: range,
        hint: hint,
        placeholder: placeholder,
        alert: alert,
      );
}

/// Ligne de l'historique : heure, auteur, valeurs (hors norme ou non).
class ReadingEntry extends Equatable {
  const ReadingEntry(
    this.time,
    this.author,
    this.values, {
    this.id = '',
    this.details = const [],
    this.inputs = const [],
    this.pain,
    this.canEdit = false,
  });

  final String time;
  final String author;
  final List<(String, bool)> values;
  final String id;
  final List<(String, String, String, bool)> details;
  final List<VitalInputField> inputs;
  final int? pain;
  final bool canEdit;

  @override
  List<Object?> get props => [
    id,
    time,
    author,
    values,
    details,
    inputs,
    pain,
    canEdit,
  ];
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
    this.tableHeaders = const [],
    this.painEnabled = true,
    this.painLabel = 'Douleur',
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

  /// En-têtes des colonnes de [tableRows] (abrégés des paramètres).
  final List<String> tableHeaders;

  /// L'établissement relève la douleur (échelle de 0 à 10).
  final bool painEnabled;
  final String painLabel;
  bool get canRecord => inputs.isNotEmpty || painEnabled;

  /// Mêmes données, avec une autre saisie du relevé.
  VitalsData withInputs(List<VitalInputField> inputs, int pain) => VitalsData(
    patient: patient,
    readingTime: readingTime,
    series: series,
    xLabels: xLabels,
    sheetXLabels: sheetXLabels,
    times: times,
    periods: periods,
    inputs: inputs,
    pain: pain,
    lastPressure: lastPressure,
    lastPressureFlag: lastPressureFlag,
    readingCount: readingCount,
    history: history,
    tableRows: tableRows,
    tableHeaders: tableHeaders,
    painEnabled: painEnabled,
    painLabel: painLabel,
  );

  @override
  List<Object?> get props => [
    patient,
    readingTime,
    series,
    inputs,
    pain,
    readingCount,
    painEnabled,
    painLabel,
    history,
    tableRows,
  ];
}

/// Relevé saisi : texte tapé pour chaque paramètre, douleur choisie.
class VitalsEntry extends Equatable {
  const VitalsEntry({required this.values, this.pain, this.readingId});

  final String? readingId;

  /// Code du paramètre → texte tapé (`38,6`, `135 / 85`).
  final Map<String, String> values;
  final int? pain;

  @override
  List<Object?> get props => [values, pain, readingId];
}
