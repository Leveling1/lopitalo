import 'package:equatable/equatable.dart';

enum ServiceFieldKind { vital, followup }

/// Un libellé de saisie propre à un service. Le code identifie les données.
class ServiceField extends Equatable {
  const ServiceField({
    required this.code,
    required this.label,
    this.unit = '',
    this.decimals = 0,
    this.enabled = true,
    this.measurementCode,
    this.canEditUnit = true,
  });

  static const customVitalPrefix = 'unit_vital_';
  static const _measurementPrefix = 'vital-unit:';

  static bool isMeasurementVersion(String code) =>
      code.startsWith(_measurementPrefix);

  static String fieldCode(String measurementCode) =>
      isMeasurementVersion(measurementCode)
      ? measurementCode.split(':')[1]
      : measurementCode;

  static String versionCode(String fieldCode, String id) =>
      '$_measurementPrefix$fieldCode:$id';

  static const customFollowupPrefix = 'unit_followup_';

  final String code, label, unit;
  final int decimals;
  final bool enabled, canEditUnit;
  final String? measurementCode;

  @override
  List<Object?> get props => [
    code,
    label,
    unit,
    decimals,
    enabled,
    measurementCode,
    canEditUnit,
  ];
}
