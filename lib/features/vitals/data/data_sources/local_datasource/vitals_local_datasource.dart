import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/clinical/vital_flags.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/database/services/service_field_store.dart';
import 'package:lopitalo/core/database/services/vital_reading_versions.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';

/// Aucun dossier de patient n'est ouvert.
class NoOpenPatientException implements Exception {
  const NoOpenPatientException();
}

/// Le patient est sorti : son dossier se consulte, sans nouvelle saisie.
class DischargedPatientException extends NoOpenPatientException {
  const DischargedPatientException();
}

class VitalFieldUnavailableException implements Exception {
  const VitalFieldUnavailableException();
}

/// Base locale de la feature « Signes vitaux ».
class VitalsLocalDataSource {
  VitalsLocalDataSource({
    required DatabaseManager manager,
    required LocalWriter writer,
    required ClinicalReader reader,
    required ClinicalContext context,
    required CurrentAccountHolder current,
    DateTime Function()? now,
  }) : _manager = manager,
       _current = current,
       _writer = writer,
       _reader = reader,
       _context = context,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final LocalWriter _writer;
  final ClinicalReader _reader;
  final ClinicalContext _context;
  final CurrentAccountHolder _current;
  final DateTime Function() _now;

  AppDatabase get _db => _manager.db;

  /// Relevés affichés sur la feuille de surveillance.
  static const _chartReadings = 12;

  Future<PatientRow> _patient() async {
    final id = _context.patientId;
    if (id == null) throw const NoOpenPatientException();
    return (_db.select(
      _db.patients,
    )..where((p) => p.id.equals(id))).getSingle();
  }

  ServiceFieldStore get _fields => ServiceFieldStore(_db, _writer);

  Future<UnitRow?> _unit(String? id) async {
    if (id == null) return null;
    return (_db.select(
      _db.units,
    )..where((u) => u.id.equals(id))).getSingleOrNull();
  }

  Future<VitalsData> readData() async {
    final now = _now();
    final patient = await _patient();
    final stay = await _reader.openStayOf(patient.id);
    final unit = await _unit(
      stay?.admission.unitId ??
          (_context.admissionId == null
              ? null
              : (await _reader.stay(_context.admissionId!)).admission.unitId),
    );
    final parameters = await _fields.vitalParameters(patient.establishmentId);
    final fields = unit == null
        ? const <ServiceField>[]
        : await _fields.vitalFields(unit, parameters);
    final byCode = {for (final p in parameters) p.code: p};
    final labels = {for (final field in fields) field.code: field.label};
    final inputs = unit == null
        ? parameters
              .where(
                (p) =>
                    !p.code.startsWith(ServiceField.customVitalPrefix) &&
                    !ServiceField.isMeasurementVersion(p.code),
              )
              .toList()
        : [
            for (final field in fields)
              if (field.enabled) ?byCode[field.measurementCode ?? field.code],
          ];
    final previousValues = await _previousValues(patient.id, inputs);
    final readings = await VitalReadingVersions(_db).readings(patient.id);
    final accessibleUnits = await _reader.careUnits();
    final values = {
      for (final r in readings.take(40))
        r.id: await _reader.readingValues(r.id),
    };
    final measured = {
      for (final reading in values.values)
        for (final value in reading) value.parameter.id: value.parameter,
    };
    final inputIds = inputs.map((p) => p.id).toSet();
    final charted = [
      for (final p in parameters)
        if (p.valueType != 'scale' &&
            ((inputIds.contains(p.id) && p.showChart) ||
                measured.containsKey(p.id)))
          p,
    ];
    final ranges = {
      for (final p in {...inputs, ...measured.values})
        p.id: await _reader.rangeFor(p, patient, now),
    };
    String label(VitalParameterRow p) =>
        labels[ServiceField.fieldCode(p.code)] ?? p.name;
    final multipleUnits = <String>{};
    final seenCodes = <String>{};
    for (final parameter in charted) {
      final code = ServiceField.fieldCode(parameter.code);
      if (!seenCodes.add(code)) multipleUnits.add(code);
    }
    String labelWithUnit(VitalParameterRow p) =>
        '${label(p)} (${p.unit ?? 'sans unité'})';
    final recent = readings.take(_chartReadings).toList().reversed.toList();
    final latest = readings.isEmpty ? null : values[readings.first.id];
    final pressure = latest
        ?.where((v) => ServiceField.fieldCode(v.parameter.code) == 'bp')
        .firstOrNull;
    final painParam = parameters
        .where((p) => p.valueType == 'scale')
        .firstOrNull;
    final lastPain = latest == null || painParam == null
        ? null
        : ClinicalReader.valueOf(latest, painParam.code);
    final name = '${patient.lastName} ${patient.firstName}';
    return VitalsData(
      patient: stay == null ? name : '$name · ${stay.bedLabel}',
      readingTime: ClinicalFormat.time(now),
      series: [
        for (final p in charted)
          _series(
            p.copyWith(name: label(p)),
            ranges[p.id]!,
            recent,
            values,
            unitChanged:
                ServiceField.isMeasurementVersion(p.code) ||
                multipleUnits.contains(ServiceField.fieldCode(p.code)),
            chipLabel: multipleUnits.contains(ServiceField.fieldCode(p.code))
                ? labelWithUnit(p)
                : label(p),
          ),
      ],
      xLabels: _xLabels(recent),
      sheetXLabels: [
        for (final (i, r) in recent.indexed)
          i == 0 || !_sameDay(recent[i - 1].takenAt, r.takenAt)
              ? '${ClinicalFormat.dayMonth(r.takenAt)} ${ClinicalFormat.time(r.takenAt)}'
              : ClinicalFormat.time(r.takenAt),
      ],
      times: [for (final r in recent) _stamp(r.takenAt)],
      periods: const ['24 h', '48 h', 'Séjour'],
      inputs: [
        for (final p in inputs)
          if (p.valueType == 'number' || p.valueType == 'pair')
            VitalInputField(
              label(p),
              '',
              p.unit ?? '',
              code: p.code,
              pair: p.valueType == 'pair',
              decimals: p.decimals,
              range: ranges[p.id]!,
              placeholder: previousValues[p.id] ?? '—',
            ),
      ],
      pain: lastPain?.value.valueNum?.round() ?? 0,
      painEnabled: painParam != null && inputIds.contains(painParam.id),
      painLabel: painParam == null ? 'Douleur' : label(painParam),
      lastPressure: pressure == null
          ? '—'
          : '${pressure.text} ${pressure.parameter.unit ?? ''}'.trim(),
      lastPressureFlag: pressure?.flag?.label() ?? '',
      readingCount: readings.length,
      history: [
        for (final r in readings.take(20))
          ReadingEntry(
            ClinicalFormat.moment(r.takenAt, now),
            await _reader.shortName(r.takenBy),
            [
              for (final v in values[r.id] ?? const <ShownVital>[])
                (v.text, v.flag?.isAlert ?? false),
            ],
            id: r.id,
            canEdit:
                stay != null &&
                r.admissionId == stay.admission.id &&
                accessibleUnits.any((u) => u.id == stay.admission.unitId),
            details: [
              for (final v in values[r.id] ?? const <ShownVital>[])
                (
                  label(v.parameter),
                  v.parameter.valueType == 'pair'
                      ? '${v.text} ${v.parameter.unit ?? ''}'.trim()
                      : v.text,
                  v.flag?.label() ?? '',
                  v.flag?.isAlert ?? false,
                ),
            ],
            inputs: [
              for (final v in values[r.id] ?? const <ShownVital>[])
                if (v.parameter.valueType == 'number' ||
                    v.parameter.valueType == 'pair')
                  VitalInputField(
                    label(v.parameter),
                    _inputText(v),
                    v.parameter.unit ?? '',
                    code: v.parameter.code,
                    pair: v.parameter.valueType == 'pair',
                    decimals: v.parameter.decimals,
                    range: ranges[v.parameter.id] ?? const VitalRange(),
                  ),
            ],
            pain: ClinicalReader.valueOf(
              values[r.id] ?? [],
              'pain',
            )?.value.valueNum?.round(),
          ),
      ],
      tableHeaders: [
        for (final p in charted)
          if (multipleUnits.contains(ServiceField.fieldCode(p.code)) ||
              ServiceField.isMeasurementVersion(p.code))
            labelWithUnit(p)
          else
            label(p) == p.name ? p.shortName ?? p.name : label(p),
      ],
      tableRows: [
        for (final r in readings.take(_chartReadings))
          (
            _stamp(r.takenAt),
            [
              for (final p in charted)
                if (ClinicalReader.valueOf(values[r.id]!, p.code) case final v)
                  v == null
                      ? ('—', false)
                      : (
                          p.unit == null
                              ? v.text
                              : v.text.replaceAll(' ${p.unit}', ''),
                          v.flag?.isAlert ?? false,
                        ),
            ],
          ),
      ],
    );
  }

  static String _inputText(ShownVital shown) {
    String number(double? value) => value == null
        ? ''
        : ClinicalFormat.number(value, shown.parameter.decimals);
    final first = number(shown.value.valueNum);
    return shown.parameter.valueType == 'pair'
        ? '$first / ${number(shown.value.valueNum2)}'
        : first;
  }

  /// Cherche chaque paramètre indépendamment, sans limite d'ancienneté.
  Future<Map<String, String>> _previousValues(
    String patientId,
    List<VitalParameterRow> parameters,
  ) async {
    final result = <String, String>{};
    final readings = _db.vitalReadings;
    final values = _db.vitalValues;
    for (final parameter in parameters) {
      if (parameter.valueType != 'number' && parameter.valueType != 'pair') {
        continue;
      }
      final query =
          _db.select(values).join([
              innerJoin(readings, readings.id.equalsExp(values.readingId)),
            ])
            ..where(
              readings.patientId.equals(patientId) &
                  readings.deletedAt.isNull() &
                  values.deletedAt.isNull() &
                  values.parameterId.equals(parameter.id) &
                  values.valueNum.isNotNull(),
            )
            ..orderBy([
              OrderingTerm.desc(readings.takenAt),
              OrderingTerm.desc(readings.createdAt),
            ])
            ..limit(1);
      if (parameter.valueType == 'pair') {
        query.where(values.valueNum2.isNotNull());
      }
      final row = await query.getSingleOrNull();
      if (row == null) continue;
      final effective = await _reader.readingValues(row.readTable(readings).id);
      final value = ClinicalReader.valueOf(effective, parameter.code)?.value;
      if (value?.valueNum == null) continue;
      final first = ClinicalFormat.number(value!.valueNum!, parameter.decimals);
      result[parameter.id] = parameter.valueType == 'pair'
          ? '$first/${ClinicalFormat.number(value.valueNum2!, parameter.decimals)}'
          : first;
    }
    return result;
  }

  VitalSeries _series(
    VitalParameterRow p,
    VitalRange range,
    List<VitalReadingRow> recent,
    Map<String, List<ShownVital>> values, {
    required bool unitChanged,
    required String chipLabel,
  }) {
    final points = [
      for (final r in recent)
        ClinicalReader.valueOf(values[r.id]!, p.code)?.value,
    ];
    final plot = unitChanged
        ? points.whereType<VitalValueRow>().toList()
        : points;
    final measuredTimes = unitChanged
        ? _xLabels([
            for (final (i, reading) in recent.indexed)
              if (points[i] != null) reading,
          ])
        : null;
    final pair = p.valueType == 'pair';
    final numbers = [
      for (final v in points)
        if (v?.valueNum != null) v!.valueNum!,
      for (final v in points)
        if (v?.valueNum2 != null) v!.valueNum2!,
      ?range.normalLow,
      ?range.normalHigh,
    ];
    final (min, max, ticks) = _scale(numbers);
    final low = range.normalLow ?? min;
    final high = range.normalHigh ?? max;
    String n(double v) => ClinicalFormat.number(v, p.decimals);
    final normal = range.normalLow != null && range.normalHigh != null
        ? '${n(low)}–${n(high)}'
        : range.normalLow != null
        ? '≥ ${n(low)}'
        : range.normalHigh != null
        ? '≤ ${n(high)}'
        : '';
    final unit = p.unit ?? '';
    return VitalSeries(
      code: p.code,
      name: p.name,
      shortName: chipLabel,
      measuredTimes: measuredTimes,
      unit: unit,
      range: [unit, if (normal.isNotEmpty) normal].join(' · '),
      min: min,
      max: max,
      normalLow: low,
      normalHigh: high,
      ticks: ticks,
      sheetTicks: ticks.length > 3
          ? [ticks.first, ticks[ticks.length ~/ 2], ticks.last]
          : ticks,
      // Mesure absente : on reprend la précédente pour garder la courbe.
      values: pair ? null : _filled([for (final v in plot) v?.valueNum]),
      pressures: pair
          ? [
              for (final v in plot)
                (
                  (v?.valueNum ?? low).round(),
                  (v?.valueNum2 ?? v?.valueNum ?? low).round(),
                ),
            ]
          : null,
      decimals: p.decimals,
      note: normal.isEmpty
          ? null
          : pair
          ? 'Chaque trait relie la diastolique (bas) à la systolique (haut), '
                'comme sur la feuille papier. Zone grise : systolique '
                'normale ($normal).'
          : 'Zone grise : normale ($normal). Points rouges : hors norme.',
    );
  }

  static List<double> _filled(List<double?> values) {
    final first = values.whereType<double>().firstOrNull ?? 0;
    var last = first;
    return [for (final v in values) last = v ?? last];
  }

  /// Bornes et graduations lisibles autour des valeurs.
  static (double, double, List<double>) _scale(List<double> numbers) {
    if (numbers.isEmpty) return (0, 10, const [0, 5, 10]);
    var lo = numbers.reduce(math.min);
    var hi = numbers.reduce(math.max);
    if (hi - lo < 1) {
      lo -= 1;
      hi += 1;
    }
    final raw = (hi - lo) / 3;
    final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor());
    final step = [
      1,
      2,
      5,
      10,
    ].map((m) => m * magnitude).firstWhere((s) => s >= raw).toDouble();
    final min = (lo / step).floor() * step;
    final max = (hi / step).ceil() * step;
    return (min, max, [for (var t = min; t <= max + step / 2; t += step) t]);
  }

  static List<String> _xLabels(List<VitalReadingRow> recent) => [
    for (final (i, r) in recent.indexed)
      i == recent.length - 1
          ? ClinicalFormat.time(r.takenAt)
          : i == 0 || !_sameDay(recent[i - 1].takenAt, r.takenAt)
          ? ClinicalFormat.dayMonth(r.takenAt)
          : '',
  ];

  static bool _sameDay(DateTime a, DateTime b) =>
      ClinicalFormat.calendarDays(a, b) == 0;

  static String _stamp(DateTime d) =>
      '${ClinicalFormat.dayMonth(d)} ${ClinicalFormat.time(d)}';

  /// Enregistre un relevé ; chaque valeur est lue selon les normes du
  /// patient (normale, basse, élevée, critique).
  Future<void> record(
    Map<String, (double, double?)> entered, {
    String? readingId,
  }) async {
    await _writer.transaction(
      () => _writeReading(entered, readingId: readingId),
    );
    _context.notify(ClinicalChange.data);
  }

  Future<void> _writeReading(
    Map<String, (double, double?)> entered, {
    String? readingId,
  }) async {
    final now = _now();
    final patient = await _patient();
    final stay = await _reader.openStayOf(patient.id);
    final opened = _context.admissionId;
    if (opened != null &&
        (await _reader.stay(opened)).admission.dischargedAt != null) {
      throw const DischargedPatientException();
    }
    VitalReadingRow? original;
    if (readingId != null) {
      original =
          await (_db.select(_db.vitalReadings)..where(
                (r) =>
                    r.id.equals(readingId) &
                    r.patientId.equals(patient.id) &
                    r.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      final units = await _reader.careUnits();
      if (original == null ||
          VitalReadingVersions.target(original) != null ||
          stay == null ||
          original.admissionId != stay.admission.id ||
          !units.any((u) => u.id == stay.admission.unitId)) {
        throw const NoOpenPatientException();
      }
    }
    final parameters = {
      for (final p in await (_db.select(
        _db.vitalParameters,
      )..where((p) => p.establishmentId.equals(patient.establishmentId))).get())
        p.code: p,
    };
    final unit = await _unit(stay?.admission.unitId);
    final configuration = unit == null
        ? const <String, ServiceField>{}
        : await _fields.overrides(
            unit.id,
            unit.establishmentId,
            ServiceFieldKind.vital,
          );
    final rows = <String, Map<String, Object?>>{};
    if (original != null) {
      for (final v in await _reader.readingValues(original.id)) {
        rows[v.parameter.id] = {
          'parameter_id': v.parameter.id,
          'value_num': v.value.valueNum,
          'value_num2': v.value.valueNum2,
          'value_text': v.value.valueText,
          'flag': v.value.flag,
        };
      }
    }
    for (final MapEntry(key: code, value: (first, second)) in entered.entries) {
      final p = parameters[code];
      final fieldCode = ServiceField.fieldCode(code);
      final field = configuration[fieldCode];
      final scoped =
          code.startsWith(ServiceField.customVitalPrefix) ||
          ServiceField.isMeasurementVersion(code);
      if (p == null ||
          (original == null &&
              (p.archivedAt != null ||
                  p.deletedAt != null ||
                  field?.enabled == false ||
                  (field != null &&
                      code != (field.measurementCode ?? fieldCode)) ||
                  (scoped && field?.enabled != true))) ||
          (original != null && scoped && !rows.containsKey(p.id))) {
        throw const VitalFieldUnavailableException();
      }
      final range = await _reader.rangeFor(
        p,
        patient,
        original?.takenAt ?? now,
      );
      rows[p.id] = {
        'parameter_id': p.id,
        'value_num': first,
        'value_num2': second,
        'flag': range.evaluate(first)?.code,
      };
    }
    final savedId = await _writer.insert('vital_readings', {
      'patient_id': patient.id,
      'admission_id': original?.admissionId ?? stay?.admission.id,
      'visit_id': original?.visitId,
      'taken_at': (original?.takenAt ?? now).toUtc(),
      'taken_by': original?.takenBy ?? _current.valueOrNull?.accountId,
      'note': original == null
          ? null
          : VitalReadingVersions.encode(original.id),
    });
    for (final row in rows.values) {
      await _writer.insert('vital_values', {'reading_id': savedId, ...row});
    }
  }
}
