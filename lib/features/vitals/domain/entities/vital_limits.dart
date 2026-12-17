import 'vitals_data.dart';

/// Limites **impossibles à dépasser** pour un être humain.
///
/// Elles arrêtent une faute de frappe (395 au lieu de 39,5), pas une valeur
/// grave : les normes, elles, restent réglées par l'établissement. Elles sont
/// très larges, nouveau-nés compris, et ne s'appliquent que dans l'unité
/// indiquée : un établissement peut en utiliser une autre.
abstract final class VitalLimits {
  static const _limits = <(String, String), (double, double)>{
    ('temp', '°C'): (20, 46),
    ('pulse', '/min'): (10, 350),
    ('spo2', '%'): (10, 100),
    ('resp', '/min'): (1, 150),
    ('glucose', 'mg/dL'): (5, 2500),
    ('weight', 'kg'): (0.2, 500),
    ('height', 'cm'): (20, 260),
    ('muac', 'cm'): (4, 80),
    ('head_circumference', 'cm'): (15, 80),
    ('diuresis', 'mL/h'): (0, 5000),
  };
  static const _systolic = (30.0, 350.0);
  static const _diastolic = (5.0, 250.0);

  /// Vrai si la saisie est certainement une erreur.
  static bool isImpossible(VitalInputField field, (double, double?) value) {
    bool outside(double v, (double, double) l) => v < l.$1 || v > l.$2;
    final (first, second) = value;
    if (field.pair && field.unit == 'mmHg') {
      return outside(first, _systolic) ||
          (second != null && (outside(second, _diastolic) || second >= first));
    }
    final limits = _limits[(field.code, field.unit)];
    return limits != null && outside(first, limits);
  }
}
