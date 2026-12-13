/// Lecture d'une valeur par rapport aux normes de l'établissement.
enum VitalFlag {
  normal,
  low,
  high,
  critical;

  bool get isAlert => this != normal;

  /// Code enregistré dans `vital_values.flag`.
  String get code => name;

  static VitalFlag? fromCode(String? code) =>
      values.where((f) => f.name == code).firstOrNull;

  /// « normale », « basse », « élevée », « critique ».
  String label({bool masculine = false}) => switch (this) {
    normal => masculine ? 'normal' : 'normale',
    low => masculine ? 'bas' : 'basse',
    high => masculine ? 'élevé' : 'élevée',
    critical => 'critique',
  };
}

/// Bornes d'un paramètre (toutes facultatives).
class VitalRange {
  const VitalRange({
    this.normalLow,
    this.normalHigh,
    this.criticalLow,
    this.criticalHigh,
  });

  final double? normalLow;
  final double? normalHigh;
  final double? criticalLow;
  final double? criticalHigh;

  /// `null` si aucune borne n'est connue.
  VitalFlag? evaluate(double value) {
    if (normalLow == null &&
        normalHigh == null &&
        criticalLow == null &&
        criticalHigh == null) {
      return null;
    }
    if ((criticalLow != null && value <= criticalLow!) ||
        (criticalHigh != null && value >= criticalHigh!)) {
      return VitalFlag.critical;
    }
    if (normalLow != null && value < normalLow!) return VitalFlag.low;
    if (normalHigh != null && value > normalHigh!) return VitalFlag.high;
    return VitalFlag.normal;
  }

  /// Le pire des deux (tension : systolique et diastolique).
  static VitalFlag? worst(VitalFlag? a, VitalFlag? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.index >= b.index ? a : b;
  }
}
