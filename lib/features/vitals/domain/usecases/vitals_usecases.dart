import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/vitals/domain/entities/vital_limits.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';

/// Lit les relevés du patient ouvert.
class GetVitalsData extends UseCase<VitalsData, NoParams> {
  GetVitalsData(this._repository, this._current);

  final VitalsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, VitalsData>> call(NoParams params) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.getVitalsData();
  }
}

/// Lecture d'un texte tapé : `38,6`, `135 / 85`. `null` si illisible.
(double, double?)? parseVital(String text, {required bool pair}) {
  double? number(String s) {
    final value = double.tryParse(s.trim().replaceAll(',', '.'));
    return value != null && value.isFinite ? value : null;
  }

  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  if (!pair) {
    final v = number(trimmed);
    return v == null ? null : (v, null);
  }
  final parts = trimmed.split('/');
  if (parts.length != 2) return null;
  final a = number(parts[0]);
  final b = number(parts[1]);
  return a == null || b == null ? null : (a, b);
}

/// Interprète la saisie : une valeur hors norme passe tout de suite en
/// rouge, avec le mot et la plage normale.
class InterpretVitalInput {
  const InterpretVitalInput();

  /// Réunit les deux champs sans perdre la pression déjà saisie.
  VitalInputField pressure(
    VitalInputField field,
    String text, {
    required bool systolic,
  }) {
    final first = systolic ? text : field.systolic;
    final second = systolic ? field.diastolic : text;
    return call(
      field,
      first.trim().isEmpty && second.trim().isEmpty ? '' : '$first / $second',
    );
  }

  VitalInputField call(VitalInputField field, String text) {
    final parsed = parseVital(text, pair: field.pair);
    if (parsed == null) {
      final unreadable = text.trim().isNotEmpty;
      return field.withValue(
        text,
        hint: unreadable
            ? (field.pair
                  ? 'Saisissez les deux valeurs : systolique et diastolique.'
                  : 'Nombre attendu')
            : null,
        alert: unreadable,
      );
    }
    if (VitalLimits.isImpossible(field, parsed)) {
      return field.withValue(
        text,
        hint: 'Valeur impossible, vérifiez',
        alert: true,
      );
    }
    // Tension : les normes portent sur la systolique.
    final flag = field.range.evaluate(parsed.$1);
    if (flag == null) return field.withValue(text);
    final label = flag.label();
    final capital = '${label[0].toUpperCase()}${label.substring(1)}';
    if (!flag.isAlert) return field.withValue(text, hint: capital);
    return field.withValue(
      text,
      hint: '$capital${_normal(field)}',
      alert: true,
    );
  }

  static String _normal(VitalInputField f) {
    final low = f.range.normalLow;
    final high = f.range.normalHigh;
    String n(double v) => ClinicalFormat.number(v, f.decimals);
    if (low != null && high != null) return ' · normale ${n(low)}–${n(high)}';
    if (low != null) return ' · normale ≥ ${n(low)}';
    if (high != null) return ' · normale ≤ ${n(high)}';
    return '';
  }
}

/// Enregistre un relevé : chaque valeur doit être lisible, et il en faut
/// au moins une.
class RecordVitals extends UseCase<Unit, (VitalsEntry, List<VitalInputField>)> {
  RecordVitals(this._repository, this._current);

  final VitalsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(
    (VitalsEntry, List<VitalInputField>) params,
  ) async {
    final denied = _current.deniedUnless({Permissions.vitalsWrite});
    if (denied != null) return Left(denied);
    final (entry, fields) = params;
    final values = <String, (double, double?)>{};
    for (final field in fields) {
      final text = entry.values[field.code] ?? '';
      if (text.trim().isEmpty) {
        if (entry.readingId != null) {
          return Left(
            ValidationFailure(
              '${field.label} : renseignez la valeur corrigée.',
            ),
          );
        }
        continue;
      }
      final parsed = parseVital(text, pair: field.pair);
      if (parsed == null) {
        return Left(ValidationFailure('${field.label} : valeur illisible.'));
      }
      if (VitalLimits.isImpossible(field, parsed)) {
        return Left(
          ValidationFailure(
            '${field.label} : valeur impossible. Vérifiez la saisie.',
          ),
        );
      }
      values[field.code] = parsed;
    }
    if (entry.pain != null) values['pain'] = (entry.pain!.toDouble(), null);
    if (values.isEmpty) {
      return const Left(ValidationFailure('Saisissez au moins une valeur.'));
    }
    return _repository.record(values, readingId: entry.readingId);
  }
}
