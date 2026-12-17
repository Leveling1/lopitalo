import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/clinical/exam_status.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/services/care_task_store.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

/// Base locale de la feature « Accueil » : des résumés lus dans la base.
class HomeLocalDataSource {
  HomeLocalDataSource({
    required DatabaseManager manager,
    required ClinicalReader reader,
    required ClinicalContext context,
    required CurrentAccountHolder current,
    required LocalSessionStore sessions,
    required CareTaskStore tasks,
    DateTime Function()? now,
  }) : _manager = manager,
       _reader = reader,
       _context = context,
       _current = current,
       _sessions = sessions,
       _tasks = tasks,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final ClinicalReader _reader;
  final ClinicalContext _context;
  final CurrentAccountHolder _current;
  final LocalSessionStore _sessions;
  final CareTaskStore _tasks;
  final DateTime Function() _now;

  AppDatabase get _db => _manager.db;

  /// Jours montrés dans le flux des admissions et des sorties.
  static const _flowDays = 14;

  /// Résultats signalés : ceux des dernières 24 h.
  static const _resultWindow = Duration(hours: 24);

  Future<HomeOverview> readOverview() async {
    final now = _now();
    final units = await _reader.careUnits();
    final unit = await _reader.activeUnit();
    final staysByUnit = <String, List<OpenStay>>{
      for (final u in units) u.id: await _reader.openStays(u.id),
    };
    final stays = unit == null ? const <OpenStay>[] : staysByUnit[unit.id]!;
    final all = [for (final list in staysByUnit.values) ...list];
    final open = await _openRequests();
    final unseen = _unseen(all, now);
    final urgentWaiting = [
      for (final r in open)
        if (r.isUrgent && !_received(r)) r,
    ];
    final shiftEnd = await _shiftEnd(now);
    final beds = await _bedsByUnit();
    final occupancy = [
      for (final u in units)
        ServiceOccupancy(
          u.name,
          staysByUnit[u.id]!.where((s) => s.bed != null).length,
          beds[u.id] ?? 0,
          unitId: u.id,
        ),
    ];
    final totalBeds = occupancy.fold<int>(0, (a, o) => a + o.total);
    final freeBeds = occupancy.fold<int>(0, (a, o) => a + math.max(0, o.free));
    final unitFree = unit == null
        ? 0
        : math.max(
            0,
            (beds[unit.id] ?? 0) - stays.where((s) => s.bed != null).length,
          );
    // Comme la page Alertes : seulement les patients encore hospitalisés.
    final present = {for (final s in all) s.patient.id};
    final alertCount =
        unseen.length +
        urgentWaiting.where((r) => present.contains(r.patientId)).length;
    final today = DateTime(now.year, now.month, now.day);
    final flow = await _flow(today);
    final unitPatients = {for (final s in stays) s.patient.id};
    return HomeOverview(
      alarm: await _alarm(stays, unseen, urgentWaiting, now),
      todos: await _todos(stays, unseen, now),
      serviceFigures: [
        HomeFigure('${stays.length}', 'patients'),
        HomeFigure('$unitFree', 'lits libres'),
        HomeFigure(
          '${stays.where((s) => _sameDay(s.admission.plannedDischargeAt, today)).length}',
          'sorties prévues',
        ),
        HomeFigure(
          '${open.where((r) => unitPatients.contains(r.patientId)).length}',
          'examens en cours',
        ),
      ],
      tasksDeadline: ClinicalFormat.time(shiftEnd),
      tasks: await _tasksBefore(stays, shiftEnd),
      labReminder: await _labReminder(),
      urgentQueue: [
        for (final r in open.where((r) => r.isUrgent))
          await _queueEntry(r, now),
      ],
      pendingQueue: [
        for (final r in open.where((r) => !r.isUrgent && !_received(r)).take(4))
          await _queueEntry(r, now),
      ],
      inProgressCount: open.where(_received).length,
      directionFigures: [
        HomeFigure('${all.length}', 'patients'),
        HomeFigure('$freeBeds', 'lits libres'),
        HomeFigure('$alertCount', 'alertes', alert: alertCount > 0),
      ],
      occupancy: occupancy,
      todayFigures: [
        HomeFigure('${flow.admissions.last}', 'Admissions'),
        HomeFigure('${flow.discharges.last}', 'Sorties'),
      ],
      kpis: [
        (HomeFigure('${all.length}', 'Patients hospitalisés'), null),
        (HomeFigure('$freeBeds', 'Lits libres'), 'sur $totalBeds'),
        (
          HomeFigure('$alertCount', 'Alertes en cours', alert: alertCount > 0),
          null,
        ),
        (
          HomeFigure(
            '${urgentWaiting.length}',
            'Examens urgents en attente',
            alert: urgentWaiting.isNotEmpty,
          ),
          null,
        ),
      ],
      flow: flow,
      openAlerts: await _openAlerts(unseen, urgentWaiting, units, now),
    );
  }

  static bool _sameDay(DateTime? d, DateTime day) {
    if (d == null) return false;
    final l = d.toLocal();
    return l.year == day.year && l.month == day.month && l.day == day.day;
  }

  /// Patients dont le délai « non vu » est dépassé, le plus en retard
  /// d'abord.
  static List<(OpenStay, Duration)> _unseen(
    List<OpenStay> stays,
    DateTime now,
  ) {
    final late = <(OpenStay, Duration)>[];
    for (final s in stays) {
      final delay = s.unseenDelayMin;
      if (delay == null) continue;
      final elapsed = now.difference(s.lastSeenAt ?? s.admission.admittedAt);
      if (elapsed.inMinutes >= delay) late.add((s, elapsed));
    }
    return late..sort((a, b) => b.$2.compareTo(a.$2));
  }

  static PriorityTone _tone(String? code) => PriorityTone.values.firstWhere(
    (t) => t.name == code,
    orElse: () => PriorityTone.standard,
  );

  Future<List<ExamRequestRow>> _openRequests() {
    final closed = [ExamStatus.resultEntered.code, ExamStatus.cancelled.code];
    return (_db.select(_db.examRequests)
          ..where((r) => r.deletedAt.isNull() & r.currentStatus.isNotIn(closed))
          ..orderBy([
            (r) => OrderingTerm.desc(r.isUrgent),
            (r) => OrderingTerm.asc(r.requestedAt),
          ]))
        .get();
  }

  static bool _received(ExamRequestRow r) {
    final s = ExamStatus.fromCode(r.currentStatus);
    return s == ExamStatus.received || s == ExamStatus.sampled;
  }

  Future<String> _examName(String typeId) async {
    final t = await (_db.select(
      _db.examTypes,
    )..where((x) => x.id.equals(typeId))).getSingleOrNull();
    return t?.name ?? 'Examen';
  }

  Future<String> _patientName(String patientId) async {
    final p = await (_db.select(
      _db.patients,
    )..where((x) => x.id.equals(patientId))).getSingleOrNull();
    return p == null ? '' : '${p.lastName} ${p.firstName}'.trim();
  }

  Future<HomeAlarm?> _alarm(
    List<OpenStay> stays,
    List<(OpenStay, Duration)> unseen,
    List<ExamRequestRow> urgent,
    DateTime now,
  ) async {
    final ids = {for (final s in stays) s.admission.id};
    final late = unseen
        .where(
          (x) =>
              ids.contains(x.$1.admission.id) &&
              _tone(x.$1.priority?.tone) == PriorityTone.urgent,
        )
        .firstOrNull;
    if (late != null) {
      final s = late.$1;
      return HomeAlarm(
        title:
            'Lit ${s.bedLabel} · non vu depuis '
            '${ClinicalFormat.duration(late.$2)}',
        subtitle: '${s.name} · ${s.priority?.name ?? ''}',
        patientId: s.patient.id,
        admissionId: s.admission.id,
      );
    }
    final patients = {for (final s in stays) s.patient.id: s};
    final exam = urgent.where((r) => patients.containsKey(r.patientId));
    if (exam.isEmpty) return null;
    final r = exam.first;
    final s = patients[r.patientId]!;
    return HomeAlarm(
      title:
          '${await _examName(r.examTypeId)} urgent · '
          '${ClinicalFormat.duration(now.difference(r.requestedAt))} '
          "d'attente",
      subtitle: '${s.bedLabel} · ${s.name}',
      patientId: s.patient.id,
      admissionId: s.admission.id,
      exam: true,
    );
  }

  /// À voir maintenant : non vu, constante hors norme, résultat récent.
  Future<List<HomeTodo>> _todos(
    List<OpenStay> stays,
    List<(OpenStay, Duration)> unseen,
    DateTime now,
  ) async {
    final late = {for (final (s, d) in unseen) s.admission.id: d};
    final todos = <HomeTodo>[];
    for (final s in stays) {
      HomeTodo todo(String reason, TodoReason kind, {bool alert = false}) =>
          HomeTodo(
            bed: s.bedLabel,
            patient: s.name,
            priority: s.priority?.name ?? '—',
            tone: _tone(s.priority?.tone),
            reason: reason,
            reasonKind: kind,
            alert: alert,
            patientId: s.patient.id,
            admissionId: s.admission.id,
          );
      final overdue = late[s.admission.id];
      if (overdue != null) {
        todos.add(
          todo(
            'Non vu depuis ${ClinicalFormat.duration(overdue)}',
            TodoReason.notSeen,
            alert: true,
          ),
        );
        continue;
      }
      final latest = await _reader.latestReading(s.patient.id);
      final flagged = latest?.$2
          .where((v) => v.flag?.isAlert ?? false)
          .firstOrNull;
      if (latest != null && flagged != null) {
        todos.add(
          todo(
            '${flagged.parameter.name} ${flagged.text} à '
            '${ClinicalFormat.time(latest.$1.takenAt)}',
            TodoReason.temperature,
            alert: true,
          ),
        );
        continue;
      }
      final result =
          await (_db.select(_db.examResults)
                ..where(
                  (r) =>
                      r.deletedAt.isNull() &
                      r.patientId.equals(s.patient.id) &
                      r.enteredAt.isBiggerOrEqualValue(
                        now.subtract(_resultWindow).toUtc(),
                      ),
                )
                ..orderBy([(r) => OrderingTerm.desc(r.enteredAt)])
                ..limit(1))
              .getSingleOrNull();
      if (result != null) {
        final request = await (_db.select(
          _db.examRequests,
        )..where((x) => x.id.equals(result.requestId))).getSingleOrNull();
        final exam = request == null
            ? 'examen'
            : (await _examName(request.examTypeId)).toLowerCase();
        todos.add(todo('Résultat disponible : $exam', TodoReason.result));
      }
    }
    int rank(HomeTodo t) => (t.alert ? 0 : 3) + t.tone.index;
    return todos..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  /// Fin de la garde en cours, d'après les heures réglées.
  Future<DateTime> _shiftEnd(DateTime now) async {
    final dayStart = await _sessions.intSetting('care.day_shift_start_hour', 6);
    final nightStart = await _sessions.intSetting(
      'care.night_shift_start_hour',
      18,
    );
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    if (local.hour >= dayStart && local.hour < nightStart) {
      return today.add(Duration(hours: nightStart));
    }
    final base = local.hour >= nightStart
        ? today.add(const Duration(days: 1))
        : today;
    return base.add(Duration(hours: dayStart));
  }

  Future<List<HomeTask>> _tasksBefore(
    List<OpenStay> stays,
    DateTime end,
  ) async {
    if (stays.isEmpty) return const [];
    final byPatient = {for (final s in stays) s.patient.id: s};
    final me = _current.valueOrNull?.accountId ?? '';
    final rows =
        await (_db.select(_db.reminders)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.doneAt.isNull() &
                    r.patientId.isIn(byPatient.keys) &
                    r.dueAt.isSmallerThanValue(end.toUtc()) &
                    (r.recipientKind.equals('unit_team') |
                        r.recipientAccountId.equals(me)),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.dueAt)])
              ..limit(4))
            .get();
    return [
      for (final r in rows)
        HomeTask(
          r.title,
          '${byPatient[r.patientId]!.bedLabel} · '
          '${ClinicalFormat.time(r.dueAt)}',
          id: r.id,
        ),
    ];
  }

  Future<String> _labReminder() async {
    final types = await (_db.select(
      _db.examTypes,
    )..where((t) => t.deletedAt.isNull())).get();
    final every = types
        .map((t) => t.urgentReminderMin)
        .whereType<int>()
        .fold<int?>(null, (a, b) => a == null ? b : math.min(a, b));
    return every == null
        ? ''
        : 'rappel toutes les '
              '${ClinicalFormat.duration(Duration(minutes: every))}';
  }

  Future<QueueEntry> _queueEntry(ExamRequestRow r, DateTime now) async {
    final unit = r.requestingUnitId == null
        ? null
        : await (_db.select(
            _db.units,
          )..where((u) => u.id.equals(r.requestingUnitId!))).getSingleOrNull();
    final bed = r.admissionId == null
        ? null
        : await _reader.currentBed(r.admissionId!);
    final status = ExamStatus.fromCode(r.currentStatus);
    return QueueEntry(
      requestId: r.id,
      exam: await _examName(r.examTypeId),
      where: [
        unit?.shortName ?? unit?.name ?? '',
        bed?.label ?? '',
        await _patientName(r.patientId),
      ].where((x) => x.isNotEmpty).join(' · '),
      wait: ClinicalFormat.duration(now.difference(r.requestedAt)),
      step: switch (status) {
        ExamStatus.requested => 'à recevoir',
        ExamStatus.delivered => 'déposé',
        ExamStatus.received => 'reçu',
        _ => 'en cours',
      },
      urgent: r.isUrgent,
    );
  }

  /// Lits en service de chaque service de soins.
  Future<Map<String, int>> _bedsByUnit() async {
    final query =
        _db.select(_db.beds).join([
          innerJoin(_db.rooms, _db.rooms.id.equalsExp(_db.beds.roomId)),
        ])..where(
          _db.beds.deletedAt.isNull() &
              _db.beds.archivedAt.isNull() &
              _db.rooms.deletedAt.isNull() &
              _db.rooms.archivedAt.isNull() &
              _db.beds.status.equals('in_service'),
        );
    final counts = <String, int>{};
    for (final row in await query.get()) {
      final unitId = row.readTable(_db.rooms).unitId;
      counts[unitId] = (counts[unitId] ?? 0) + 1;
    }
    return counts;
  }

  /// Admissions et sorties des 14 derniers jours.
  Future<DailyFlow> _flow(DateTime today) async {
    final start = today.subtract(const Duration(days: _flowDays - 1));
    final rows =
        await (_db.select(_db.admissions)..where(
              (a) =>
                  a.deletedAt.isNull() &
                  (a.admittedAt.isBiggerOrEqualValue(start.toUtc()) |
                      a.dischargedAt.isBiggerOrEqualValue(start.toUtc())),
            ))
            .get();
    int dayOf(DateTime d) {
      final l = d.toLocal();
      return DateTime(l.year, l.month, l.day).difference(start).inDays;
    }

    final admissions = List.filled(_flowDays, 0);
    final discharges = List.filled(_flowDays, 0);
    for (final a in rows) {
      final i = dayOf(a.admittedAt);
      if (i >= 0 && i < _flowDays) admissions[i]++;
      final out = a.dischargedAt;
      if (out != null) {
        final j = dayOf(out);
        if (j >= 0 && j < _flowDays) discharges[j]++;
      }
    }
    final inCount = admissions.fold<int>(0, (a, b) => a + b);
    final outCount = discharges.fold<int>(0, (a, b) => a + b);
    final diff = inCount - outCount;
    return DailyFlow(
      days: [
        for (var i = 0; i < _flowDays; i++)
          i.isEven || i == _flowDays - 1
              ? ClinicalFormat.dayMonth(start.add(Duration(days: i)))
              : '',
      ],
      admissions: admissions,
      discharges: discharges,
      summary:
          'Sur $_flowDays jours : $inCount admission${inCount > 1 ? 's' : ''}, '
          '$outCount sortie${outCount > 1 ? 's' : ''}. '
          '${diff == 0 ? 'Le nombre de patients est stable.' : 'Le nombre de patients a ${diff > 0 ? 'augmenté' : 'baissé'} de ${diff.abs()}.'}',
    );
  }

  Future<List<OpenAlert>> _openAlerts(
    List<(OpenStay, Duration)> unseen,
    List<ExamRequestRow> urgent,
    List<UnitRow> units,
    DateTime now,
  ) async {
    final unitName = {for (final u in units) u.id: u.name};
    final alerts = <OpenAlert>[
      for (final (s, d) in unseen.take(5))
        OpenAlert(
          s.bedLabel,
          s.name,
          unitName[s.admission.unitId] ?? '',
          '${s.priority?.name ?? 'Patient'} non vu',
          ClinicalFormat.duration(d),
        ),
    ];
    for (final r in urgent.take(5 - alerts.length)) {
      final bed = r.admissionId == null
          ? null
          : await _reader.currentBed(r.admissionId!);
      alerts.add(
        OpenAlert(
          bed?.label ?? '—',
          await _patientName(r.patientId),
          unitName[r.requestingUnitId] ?? '',
          '${await _examName(r.examTypeId)} urgent non reçu',
          ClinicalFormat.duration(now.difference(r.requestedAt)),
        ),
      );
    }
    return alerts;
  }

  Future<void> openExamRequest(String requestId) async {
    final request =
        await (_db.select(_db.examRequests)
              ..where((r) => r.id.equals(requestId) & r.deletedAt.isNull()))
            .getSingleOrNull();
    if (request == null || !ExamStatus.fromCode(request.currentStatus).isOpen) {
      throw StateError("Cette demande n'est plus en attente.");
    }
    _context.openExamRequest(request.id);
  }

  void openPatient(String patientId, String? admissionId) =>
      _context.openPatient(patientId, admissionId: admissionId);

  Future<void> completeTask(String taskId) async {
    await _tasks.setDone(
      taskId,
      done: true,
      accountId: _current.value.accountId,
      now: _now(),
    );
    _context.notify(ClinicalChange.data);
  }
}
