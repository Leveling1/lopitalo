import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/clinical/exam_status.dart';
import 'package:lopitalo/core/clinical/vital_flags.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';

/// Action refusée par l'état des données.
class LabActionException implements Exception {
  const LabActionException(this.message);

  final String message;
}

/// Base locale de la feature « Laboratoire ».
class LabLocalDataSource {
  LabLocalDataSource({
    required DatabaseManager manager,
    required LocalWriter writer,
    required ClinicalReader reader,
    required ClinicalContext context,
    required CurrentAccountHolder current,
    DateTime Function()? now,
  }) : _manager = manager,
       _writer = writer,
       _reader = reader,
       _context = context,
       _current = current,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final LocalWriter _writer;
  final ClinicalReader _reader;
  final ClinicalContext _context;
  final CurrentAccountHolder _current;
  final DateTime Function() _now;

  AppDatabase get _db => _manager.db;

  /// Nombre de résultats montrés dans l'évolution d'un paramètre.
  static const _historyLength = 3;

  Future<LabData> readData([String? requestId]) async {
    final now = _now();
    final types =
        await (_db.select(_db.examTypes)
              ..where((t) => t.deletedAt.isNull() & t.archivedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    final typeById = {for (final t in types) t.id: t};
    final open = await _openRequests();
    final rows = <(ExamRequestRow, LabRequest)>[];
    for (final r in open) {
      rows.add((r, await _queueRow(r, typeById[r.examTypeId], now)));
    }
    final urgent = [
      for (final (r, q) in rows)
        if (r.isUrgent) q,
    ];
    bool toReceive(ExamRequestRow r) => !_received(r);
    final queues = {
      LabQueueFilter.all: [for (final (_, q) in rows) q],
      LabQueueFilter.urgent: urgent,
      LabQueueFilter.toReceive: [
        for (final (r, q) in rows)
          if (toReceive(r)) q,
      ],
      LabQueueFilter.inProgress: [
        for (final (r, q) in rows)
          if (!toReceive(r)) q,
      ],
    };
    final n = queues.map((k, v) => MapEntry(k, v.length));
    final reminder = _nextReminder(open, typeById, now);
    final patientId = _context.patientId;
    final stay = _context.admissionId == null
        ? null
        : await _reader.stay(_context.admissionId!);
    final selected = requestId ?? _context.examRequestId;
    final chosen = selected == null
        ? open.firstOrNull
        : open.where((r) => r.id == selected).firstOrNull;
    final minRem = types
        .map((t) => t.urgentReminderMin)
        .whereType<int>()
        .fold<int?>(null, (a, b) => a == null ? b : math.min(a, b));
    return LabData(
      canRespond: _current.valueOrNull?.can('lab.result.write') ?? false,
      patient: patientId == null
          ? ''
          : await _patientLabel(patientId, stay?.bedLabel),
      catalog: [for (final t in types) CatalogExam(t.name, id: t.id)],
      urgentHint: minRem == null
          ? 'Le labo voit la demande en tête de file'
          : 'Le labo est rappelé toutes les '
                '${ClinicalFormat.duration(Duration(minutes: minRem))}',
      tracks: patientId == null
          ? const []
          : await _tracks(patientId, open, typeById),
      result: patientId == null ? null : await _latestResult(patientId),
      queueSubtitle:
          'Tous les services · ${open.length} '
          'demande${open.length > 1 ? 's' : ''}',
      queueTabs: [
        'Urgent · ${n[LabQueueFilter.urgent]}',
        'À recevoir · ${n[LabQueueFilter.toReceive]}',
        'En cours · ${n[LabQueueFilter.inProgress]}',
      ],
      queueTabsShort: ['Urgent · ${n[LabQueueFilter.urgent]}', 'À recevoir'],
      queueFilters: [
        'Toutes · ${n[LabQueueFilter.all]}',
        'Urgentes · ${n[LabQueueFilter.urgent]}',
        'À recevoir · ${n[LabQueueFilter.toReceive]}',
        'En cours · ${n[LabQueueFilter.inProgress]}',
      ],
      queues: queues,
      reminder: reminder == null
          ? 'Aucun rappel en attente'
          : 'Prochain rappel dans ${ClinicalFormat.duration(reminder)}',
      reminderShort: reminder == null
          ? 'Aucun rappel'
          : 'Rappel dans ${ClinicalFormat.duration(reminder)}',
      reminderDetail: "tant qu'il reste un examen urgent non reçu",
      entry: chosen == null
          ? null
          : await _entry(chosen, typeById[chosen.examTypeId], rows),
    );
  }

  /// Demandes ouvertes : l'urgent d'abord, puis la plus ancienne.
  Future<List<ExamRequestRow>> _openRequests() async {
    final closed = [ExamStatus.resultEntered.code, ExamStatus.cancelled.code];
    final rows =
        await (_db.select(_db.examRequests)
              ..where(
                (r) => r.deletedAt.isNull() & r.currentStatus.isNotIn(closed),
              )
              ..orderBy([
                (r) => OrderingTerm.desc(r.isUrgent),
                (r) => OrderingTerm.asc(r.requestedAt),
              ]))
            .get();
    return rows;
  }

  static bool _received(ExamRequestRow r) {
    final s = ExamStatus.fromCode(r.currentStatus);
    return s == ExamStatus.received || s == ExamStatus.sampled;
  }

  Future<ExamRequestEventRow?> _event(String requestId, ExamStatus s) =>
      (_db.select(_db.examRequestEvents)
            ..where(
              (e) =>
                  e.deletedAt.isNull() &
                  e.requestId.equals(requestId) &
                  e.event.equals(s.code),
            )
            ..orderBy([(e) => OrderingTerm.desc(e.at)])
            ..limit(1))
          .getSingleOrNull();

  Future<String> _place(ExamRequestRow r) async {
    String unit = '';
    final unitId = r.requestingUnitId;
    if (unitId != null) {
      final u = await (_db.select(
        _db.units,
      )..where((x) => x.id.equals(unitId))).getSingleOrNull();
      unit = u?.shortName ?? u?.name ?? '';
    }
    final bed = r.admissionId == null
        ? null
        : await _reader.currentBed(r.admissionId!);
    return [
      unit,
      if (bed != null) bed.label,
    ].where((s) => s.isNotEmpty).join(' · ');
  }

  Future<String> _patientName(String patientId) async {
    final p = await (_db.select(
      _db.patients,
    )..where((x) => x.id.equals(patientId))).getSingle();
    return '${p.lastName} ${p.firstName}'.trim();
  }

  Future<String> _patientLabel(String patientId, String? bed) async {
    final name = await _patientName(patientId);
    return bed == null || bed == '—' ? name : '$name · $bed';
  }

  Future<LabRequest> _queueRow(
    ExamRequestRow r,
    ExamTypeRow? type,
    DateTime now,
  ) async {
    final status = ExamStatus.fromCode(r.currentStatus);
    final received = _received(r)
        ? await _event(r.id, ExamStatus.received)
        : null;
    return LabRequest(
      id: r.id,
      exam: type?.name ?? 'Examen',
      patient: await _patientName(r.patientId),
      place: await _place(r),
      requested: ClinicalFormat.time(r.requestedAt),
      wait: ClinicalFormat.duration(now.difference(r.requestedAt)),
      state: switch (status) {
        ExamStatus.requested => 'À recevoir',
        ExamStatus.delivered => 'Déposé',
        ExamStatus.received => 'Reçu',
        _ => 'En cours',
      },
      step: received != null
          ? 'Reçu à ${ClinicalFormat.time(received.at)}'
          : status.label,
      urgent: r.isUrgent,
    );
  }

  /// Temps avant le prochain rappel d'un examen urgent non reçu.
  Duration? _nextReminder(
    List<ExamRequestRow> open,
    Map<String, ExamTypeRow> types,
    DateTime now,
  ) {
    Duration? next;
    for (final r in open) {
      final every = types[r.examTypeId]?.urgentReminderMin;
      if (!r.isUrgent || _received(r) || every == null || every <= 0) {
        continue;
      }
      final elapsed = now.difference(r.requestedAt).inMinutes;
      final left = Duration(minutes: every - elapsed % every);
      if (next == null || left < next) next = left;
    }
    return next;
  }

  Future<List<ExamParameterRow>> _parameters(String examTypeId) =>
      (_db.select(_db.examParameters)
            ..where(
              (p) => p.deletedAt.isNull() & p.examTypeId.equals(examTypeId),
            )
            ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
          .get();

  /// Dernières valeurs chiffrées d'un paramètre pour un patient.
  Future<List<double>> _history(String patientId, String parameterId) async {
    final query =
        _db.select(_db.examResultValues).join([
            innerJoin(
              _db.examResults,
              _db.examResults.id.equalsExp(_db.examResultValues.resultId),
            ),
          ])
          ..where(
            _db.examResults.patientId.equals(patientId) &
                _db.examResults.deletedAt.isNull() &
                _db.examResultValues.examParameterId.equals(parameterId) &
                _db.examResultValues.valueNum.isNotNull(),
          )
          ..orderBy([OrderingTerm.desc(_db.examResults.enteredAt)])
          ..limit(_historyLength);
    final rows = await query.get();
    return [
      for (final row in rows.reversed)
        row.readTable(_db.examResultValues).valueNum!,
    ];
  }

  ResultParam _param(
    ExamParameterRow p, {
    String value = '',
    String? hint,
    bool alert = false,
    List<double> history = const [],
  }) {
    final low = p.normalLow;
    final high = p.normalHigh;
    final normal = low != null && high != null
        ? '${_number(low)}–${_number(high)}'
        : low != null
        ? '≥ ${_number(low)}'
        : high != null
        ? '≤ ${_number(high)}'
        : '';
    final points = [...history, ?low, ?high];
    final lo = points.isEmpty ? 0.0 : points.reduce(math.min);
    final hi = points.isEmpty ? 1.0 : points.reduce(math.max);
    final margin = (hi - lo).abs() * 0.15 + (hi == lo ? 1 : 0);
    return ResultParam(
      id: p.id,
      name: p.name,
      value: value,
      unit: p.unit ?? '',
      normal: normal,
      hint: hint ?? (normal.isEmpty ? '' : 'Normale $normal'),
      history: history,
      normalLow: low ?? lo,
      normalHigh: high ?? hi,
      min: lo - margin,
      max: hi + margin,
      alert: alert,
      numeric: p.valueType == 'number',
      range: VitalRange(normalLow: low, normalHigh: high),
    );
  }

  Future<LabEntry> _entry(
    ExamRequestRow r,
    ExamTypeRow? type,
    List<(ExamRequestRow, LabRequest)> rows,
  ) async {
    final shown = rows.firstWhere((x) => x.$1.id == r.id).$2;
    return LabEntry(
      requestId: r.id,
      exam: shown.exam,
      patient: shown.patient,
      place: shown.place,
      received: _received(r),
      params: type == null
          ? const []
          : [for (final p in await _parameters(type.id)) _param(p)],
    );
  }

  Future<List<ExamTrack>> _tracks(
    String patientId,
    List<ExamRequestRow> open,
    Map<String, ExamTypeRow> types,
  ) async {
    final tracks = <ExamTrack>[];
    for (final r in open.where((x) => x.patientId == patientId)) {
      final received = await _event(r.id, ExamStatus.received);
      tracks.add(
        ExamTrack(
          types[r.examTypeId]?.name ?? 'Examen',
          [
            ('Demandé ${ClinicalFormat.time(r.requestedAt)}', true),
            received == null
                ? ('Reçu', false)
                : ('Reçu ${ClinicalFormat.time(received.at)}', true),
            ('Résultat', false),
          ],
          urgent: r.isUrgent,
          requestId: r.id,
        ),
      );
    }
    return tracks;
  }

  Future<LabResult?> _latestResult(String patientId) async {
    final result =
        await (_db.select(_db.examResults)
              ..where(
                (x) => x.deletedAt.isNull() & x.patientId.equals(patientId),
              )
              ..orderBy([(x) => OrderingTerm.desc(x.enteredAt)])
              ..limit(1))
            .getSingleOrNull();
    if (result == null) return null;
    final request = await (_db.select(
      _db.examRequests,
    )..where((x) => x.id.equals(result.requestId))).getSingle();
    final type = await (_db.select(
      _db.examTypes,
    )..where((x) => x.id.equals(request.examTypeId))).getSingleOrNull();
    final values = await (_db.select(
      _db.examResultValues,
    )..where((v) => v.resultId.equals(result.id))).get();
    final byParam = {for (final v in values) v.examParameterId: v};
    final params = <ResultParam>[];
    final flags = <(String, String)>[];
    for (final p
        in type == null ? <ExamParameterRow>[] : await _parameters(type.id)) {
      final v = byParam[p.id];
      if (v == null) continue;
      final flag = VitalFlag.fromCode(v.flag);
      final text = v.valueNum != null
          ? _number(v.valueNum!)
          : (v.valueText ?? '');
      final alert = flag?.isAlert ?? false;
      if (alert) flags.add(('${p.name} $text', flag!.label(masculine: true)));
      params.add(
        _param(
          p,
          value: text,
          alert: alert,
          history: v.valueNum == null
              ? const []
              : await _history(patientId, p.id),
        ),
      );
    }
    final by = await _reader.shortName(result.enteredBy);
    return LabResult(
      id: result.id,
      exam: type?.name ?? 'Examen',
      date:
          '${ClinicalFormat.dayMonth(result.enteredAt)} '
          '${ClinicalFormat.time(result.enteredAt)}',
      text: result.conclusion ?? '',
      alarm: params.isEmpty
          ? 'Résultat disponible'
          : flags.isEmpty
          ? 'Toutes les valeurs sont normales'
          : '${flags.length} valeur${flags.length > 1 ? 's' : ''} hors norme',
      validatedBy: [if (by.isNotEmpty) 'Validé par $by'].join(' · '),
      note: params.isEmpty
          ? ''
          : 'Évolution : les $_historyLength derniers résultats du patient ; '
                'zone grise = normale.',
      flags: flags,
      params: params,
    );
  }

  static String _number(double v) {
    for (var d = 0; d < 2; d++) {
      final f = math.pow(10, d);
      if ((v * f).roundToDouble() == v * f) return ClinicalFormat.number(v, d);
    }
    return ClinicalFormat.number(v, 2);
  }

  Future<void> requestExams(
    List<String> examTypeIds,
    bool urgent, {
    List<String> examNames = const [],
  }) async {
    final patientId = _context.patientId;
    if (patientId == null) {
      throw const LabActionException("Ouvrez d'abord la fiche d'un patient.");
    }
    final admissionId = _context.admissionId;
    final stay = admissionId == null ? null : await _reader.stay(admissionId);
    if (stay?.admission.dischargedAt != null) {
      throw const LabActionException("Ce patient n'est plus hospitalisé.");
    }
    final at = _now().toUtc();
    final by = _current.valueOrNull?.accountId;
    final laboratory = await _laboratoryId();
    await _writer.transaction(() async {
      final ids = [...examTypeIds];
      for (final name in examNames) {
        // Les saisies libres utilisent le schéma existant, sans paramètres imposés.
        final free =
            await (_db.select(_db.examTypes)..where(
                  (t) =>
                      t.resultKind.equals('text') &
                      t.deletedAt.isNull() &
                      t.archivedAt.isNull(),
                ))
                .get();
        // Comparaison en Dart : SQLite ne met pas les lettres accentuées en
        // minuscules, « Écho » et « écho » resteraient deux examens.
        final existing = free.where(
          (t) => t.name.toLowerCase() == name.toLowerCase(),
        );
        final typeId = existing.isEmpty
            ? await _writer.insert('exam_types', {
                'name': name,
                'result_kind': 'text',
              })
            : existing.first.id;
        ids.add(typeId);
      }
      for (final typeId in ids) {
        final type = await (_db.select(
          _db.examTypes,
        )..where((t) => t.id.equals(typeId))).getSingle();
        final id = await _writer.insert('exam_requests', {
          'patient_id': patientId,
          'admission_id': admissionId,
          'exam_type_id': typeId,
          'requesting_unit_id': stay?.admission.unitId ?? _context.unitId,
          'performing_unit_id': type.performingUnitId ?? laboratory,
          'requested_by': by,
          'requested_at': at,
          'is_urgent': urgent,
          'current_status': ExamStatus.requested.code,
        });
        await _addEvent(id, ExamStatus.requested, at);
      }
    });
    _context.notify(ClinicalChange.data);
  }

  /// Service qui répond aux examens, d'après les droits : celui des personnes
  /// autorisées à saisir un résultat. `null` s'il n'y en a pas, ou plusieurs.
  ///
  /// Sans service, le résultat d'un examen saisi librement serait refusé : rien
  /// ne prouverait que le laboratoire avait le droit d'y répondre.
  Future<String?> _laboratoryId() async {
    final rows = await _db
        .customSelect(
          'SELECT DISTINCT au.unit_id FROM account_units au '
          'JOIN units u ON u.id=au.unit_id AND u.deleted_at IS NULL '
          'AND u.archived_at IS NULL '
          'JOIN accounts a ON a.id=au.account_id AND a.deleted_at IS NULL '
          "AND a.status<>'disabled' "
          'JOIN account_roles ar ON ar.account_id=a.id '
          'AND ar.deleted_at IS NULL '
          'JOIN roles r ON r.id=ar.role_id AND r.deleted_at IS NULL '
          "AND r.scope<>'establishment' "
          'JOIN role_permissions rp ON rp.role_id=r.id '
          'AND rp.deleted_at IS NULL AND rp.permission_code=? '
          'WHERE au.deleted_at IS NULL',
          variables: [Variable(Permissions.labResultWrite)],
        )
        .get();
    return rows.length == 1 ? rows.single.data['unit_id'] as String : null;
  }

  Future<void> _addEvent(String requestId, ExamStatus s, DateTime at) =>
      _writer.insert('exam_request_events', {
        'request_id': requestId,
        'event': s.code,
        'at': at,
        'by_account_id': _current.valueOrNull?.accountId,
      });

  Future<ExamRequestRow> _openRequest(String requestId) async {
    final r = await (_db.select(
      _db.examRequests,
    )..where((x) => x.id.equals(requestId))).getSingleOrNull();
    if (r == null || !ExamStatus.fromCode(r.currentStatus).isOpen) {
      throw const LabActionException("Cette demande n'est plus en attente.");
    }
    return r;
  }

  Future<void> receive(String requestId) async {
    final r = await _openRequest(requestId);
    if (_received(r)) return;
    final at = _now().toUtc();
    await _writer.transaction(() async {
      await _addEvent(requestId, ExamStatus.received, at);
      await _writer.update('exam_requests', requestId, {
        'current_status': ExamStatus.received.code,
      });
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> recordResult(
    String requestId,
    Map<String, LabValue> values,
    String comment,
  ) async {
    final r = await _openRequest(requestId);
    final at = _now().toUtc();
    await _writer.transaction(() async {
      // Un résultat suppose un échantillon reçu : l'étape est notée.
      if (!_received(r)) await _addEvent(requestId, ExamStatus.received, at);
      final resultId = await _writer.insert('exam_results', {
        'request_id': requestId,
        'patient_id': r.patientId,
        'entered_by': _current.valueOrNull?.accountId,
        'entered_at': at,
        'conclusion': comment.isEmpty ? null : comment,
        'is_abnormal': values.values.any((v) => v.flag?.isAlert ?? false),
      });
      for (final MapEntry(key: parameterId, value: v) in values.entries) {
        await _writer.insert('exam_result_values', {
          'result_id': resultId,
          'exam_parameter_id': parameterId,
          'value_num': v.number,
          'value_text': v.text,
          'flag': v.flag?.code,
        });
      }
      await _addEvent(requestId, ExamStatus.resultEntered, at);
      await _writer.update('exam_requests', requestId, {
        'current_status': ExamStatus.resultEntered.code,
      });
    });
    _context.notify(ClinicalChange.data);
  }
}
