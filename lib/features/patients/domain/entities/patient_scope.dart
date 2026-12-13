import 'package:lopitalo/core/usecases/usecase.dart';

/// Séjours à afficher depuis les raccourcis de la direction.
class PatientScope extends NoParams {
  PatientScope({
    this.hospital = false,
    this.period = '',
    this.unitId,
    this.archived = false,
  });

  final bool archived;
  final String? unitId;
  final bool hospital;
  final String period;

  String get label => switch (period) {
    'admissions' => "Admissions d’aujourd’hui",
    'discharges' => "Sorties d’aujourd’hui",
    _ => 'Hospitalisés',
  };

  bool includes(DateTime admittedAt, DateTime? dischargedAt, DateTime now) {
    final date = period == 'discharges' ? dischargedAt : admittedAt;
    if (period.isEmpty) return dischargedAt == null;
    if (date == null) return false;
    final local = date.toLocal();
    final today = now.toLocal();
    return local.year == today.year &&
        local.month == today.month &&
        local.day == today.day;
  }
}
