import 'package:drift/drift.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/clinical/exam_status.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/entities/discharge_calendar.dart';
import 'discharge_calendar_zone.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';

/// Action refusée par l'état des données.
class AlertActionException implements Exception {
  const AlertActionException(this.message);

  final String message;
}

/// Base locale de la feature « Alertes ». Les alertes ne sont pas
/// enregistrées : elles se calculent à partir des données. Ce téléphone
/// garde seulement ce qui a été traité ou repoussé (`notifications`).
class AlertsLocalDataSource {
  AlertsLocalDataSource({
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
  String get _me => _current.valueOrNull?.accountId ?? '';

  /// Types des lignes de `notifications` tenues par les alertes.
  static const _handled = 'alert_handled';
  static const _snoozed = 'alert_snoozed';
  static const _deviceSetting = 'device_alert_setting';
  static const _deviceLabels = {
    'vibrate': 'Vibrer',
    'sound_in_silent': 'Son même en mode silencieux',
  };

  /// Résultats signalés : ceux des dernières 24 h.
  static const _resultWindow = Duration(hours: 24);

  /// (type de règle, libellé, détail).
  static const _ruleLabels = {
    'unseen': ('Patient non vu', 'Selon le niveau de priorité'),
    'urgent_exam': ('Examen urgent', 'Ne peut pas être coupé'),
    'result_available': ('Résultat disponible', 'Pour les patients du service'),
    'discharge_overdue': ('Sortie prévue', 'Aujourd’hui ou date dépassée'),
  };

  Future<AlertsData> readData([
    String? selectedId,
    bool hospital = false,
  ]) async {
    final now = _now();
    final deviceSettings = await (_db.select(
      _db.notifications,
    )..where((n) => n.type.equals(_deviceSetting))).get();
    final rules = await (_db.select(
      _db.alertRules,
    )..where((r) => r.deletedAt.isNull())).get();
    bool on(String type) =>
        rules.where((r) => r.alertType == type).firstOrNull?.enabled ?? true;
    final unit = await _reader.activeUnit();
    final units = hospital
        ? await _reader.careUnits()
        : [if (unit != null) unit];
    final stays = [for (final u in units) ...await _reader.openStays(u.id)];
    final hidden = await _hiddenIds(now);
    final all = <(AlertItem, OpenStay?)>[
      if (on('unseen')) ..._unseen(stays, now),
      if (on('discharge_overdue')) ...await _discharges(stays, now),
      if (on('urgent_exam')) ...await _urgentExams(stays, now),
      if (on('result_available')) ...await _results(stays, now),
      ...await _dueReminders(stays, now),
    ];
    final alerts =
        [
          for (final (a, s) in all)
            if (!hidden.contains(a.id)) (a, s),
        ]..sort((x, y) {
          if (x.$1.urgent != y.$1.urgent) return x.$1.urgent ? -1 : 1;
          return x.$1.triggeredAt.compareTo(y.$1.triggeredAt);
        });
    final handled = await _handledToday(now);
    final chosen =
        alerts.where((x) => x.$1.id == selectedId).firstOrNull ??
        alerts.firstOrNull;
    final exam =
        alerts
            .where(
              (x) => x.$1.kind == AlertKind.urgentExam && x.$1.id == selectedId,
            )
            .firstOrNull ??
        alerts.where((x) => x.$1.kind == AlertKind.urgentExam).firstOrNull;
    final open = _context.admissionId == null
        ? null
        : await _reader.stay(_context.admissionId!);
    final hour = now.add(const Duration(hours: 1));
    final later = DateTime(hour.year, hour.month, hour.day, hour.hour + 1);
    final urgentEvery = rules
        .where((r) => r.alertType == 'urgent_exam')
        .firstOrNull
        ?.repeatMin;
    return AlertsData(
      service: hospital ? 'Tout l’hôpital' : unit?.name ?? '',
      tabs: ['À traiter · ${alerts.length}', 'Traitées · ${handled.length}'],
      alerts: [for (final (a, _) in alerts) a],
      handled: handled,
      tableFilters: [
        'À traiter · ${alerts.length}',
        "Traitées aujourd'hui · ${handled.length}",
      ],
      detail: chosen == null ? null : await _detail(chosen.$1, chosen.$2, now),
      examReminder: exam == null
          ? null
          : await _examReminder(exam.$1, urgentEvery, now),
      reminderPatients: [
        for (final s in stays)
          ReminderPatient(
            s.patient.id,
            s.admission.id,
            '${s.bedLabel} · ${s.name}',
          ),
      ],
      openAdmissionId: open?.admission.id,
      newPatient: open == null ? '' : '${open.bedLabel} · ${open.name}',
      newWhen: ['Dans 1 h', ClinicalFormat.time(later)],
      newWhenTimes: [hour, later],
      newRepeat: const ['Une fois', 'Toutes les 4 h', 'Chaque garde'],
      newFor: ['Équipe de garde', 'Moi', await _myRoleName()],
      settings: [
        for (final r in rules)
          if (_ruleLabels[r.alertType] case (final label, final detail))
            AlertSetting(
              label,
              r.alertType == 'urgent_exam' && urgentEvery != null
                  ? 'Toutes les ${ClinicalFormat.duration(Duration(minutes: urgentEvery))}'
                        ' · ne peut pas être coupé'
                  : detail,
              id: r.id,
              value: r.enabled,
              locked: r.alertType == 'urgent_exam',
            ),
        const AlertSetting(
          'Rappels',
          'Créés par moi ou mon équipe',
          locked: true,
        ),
      ],
      soundSettings: [
        for (final entry in _deviceLabels.entries)
          AlertSetting(
            entry.value,
            null,
            id: entry.key,
            deviceLocal: true,
            value:
                deviceSettings
                    .where((s) => s.refId == entry.key)
                    .firstOrNull
                    ?.body !=
                'false',
          ),
      ],
    );
  }

  static PriorityTone _tone(String? code) => PriorityTone.values.firstWhere(
    (t) => t.name == code,
    orElse: () => PriorityTone.standard,
  );

  /// Alertes traitées ou repoussées encore cachées sur ce téléphone.
  Future<Set<String>> _hiddenIds(DateTime now) async {
    final rows =
        await (_db.select(_db.notifications)..where(
              (n) =>
                  n.accountId.equals(_me) &
                  (n.type.equals(_handled) |
                      (n.type.equals(_snoozed) &
                          n.readAt.isBiggerThanValue(now.toUtc()))),
            ))
            .get();
    return {for (final r in rows) r.refId ?? ''};
  }

  Future<List<AlertItem>> _handledToday(DateTime now) async {
    final local = now.toLocal();
    final start = DateTime(local.year, local.month, local.day).toUtc();
    final rows =
        await (_db.select(_db.notifications)
              ..where(
                (n) =>
                    n.accountId.equals(_me) &
                    n.type.equals(_handled) &
                    n.readAt.isBiggerOrEqualValue(start),
              )
              ..orderBy([(n) => OrderingTerm.desc(n.readAt)]))
            .get();
    return [
      for (final r in rows)
        AlertItem(
          id: r.refId ?? r.id,
          kind: AlertKind.values.firstWhere(
            (k) => (r.refId ?? '').startsWith('${k.name}:'),
            orElse: () => AlertKind.reminder,
          ),
          title: r.title,
          subtitle: r.body,
          time: ClinicalFormat.time(r.readAt!),
          triggeredAt: r.readAt!,
          patient: '',
          bed: '',
          duration: '—',
          notified: '',
          patientId: r.patientId,
        ),
    ];
  }

  Iterable<(AlertItem, OpenStay?)> _unseen(
    List<OpenStay> stays,
    DateTime now,
  ) sync* {
    for (final s in stays) {
      final delay = s.unseenDelayMin;
      if (delay == null) continue;
      final since = s.lastSeenAt ?? s.admission.admittedAt;
      final elapsed = now.difference(since);
      if (elapsed.inMinutes < delay) continue;
      final duration = ClinicalFormat.duration(elapsed);
      // Une nouvelle visite donne une nouvelle alerte.
      yield (
        AlertItem(
          id:
              '${AlertKind.notSeen.name}:${s.admission.id}:'
              '${since.millisecondsSinceEpoch}',
          kind: AlertKind.notSeen,
          title: '${s.priority?.name ?? 'Patient'} non vu',
          subtitle: '${s.bedLabel} · ${s.name} · depuis $duration',
          time: ClinicalFormat.time(since.add(Duration(minutes: delay))),
          triggeredAt: since.add(Duration(minutes: delay)),
          patient: s.name,
          bed: s.bedLabel,
          duration: duration,
          notified: 'Équipe de garde',
          urgent: _tone(s.priority?.tone) == PriorityTone.urgent,
          patientId: s.patient.id,
          admissionId: s.admission.id,
        ),
        s,
      );
    }
  }

  Future<List<(AlertItem, OpenStay?)>> _discharges(
    List<OpenStay> stays,
    DateTime now,
  ) async {
    final items = <(AlertItem, OpenStay?)>[];
    final account = _current.valueOrNull;
    if (account == null) return items;
    final establishment = await (_db.select(
      _db.establishments,
    )..where((e) => e.id.equals(account.establishmentId))).getSingle();
    final localNow = DischargeCalendarZone.at(now, establishment.timezone);
    for (final s in stays) {
      final planned = s.admission.plannedDischargeAt;
      if (planned == null) continue;
      final localPlanned = DischargeCalendarZone.at(
        planned,
        establishment.timezone,
      );
      if (!DischargeCalendar.isDue(localPlanned, localNow)) continue;
      final today = DischargeCalendar.isToday(localPlanned, localNow);
      items.add((
        AlertItem(
          id:
              '${AlertKind.dischargeOverdue.name}:${s.admission.id}:'
              '${planned.millisecondsSinceEpoch}:${today ? 'today' : 'overdue'}',
          kind: AlertKind.dischargeOverdue,
          title: today ? 'Sortie prévue aujourd’hui' : 'Sortie prévue dépassée',
          subtitle:
              '${s.bedLabel} · ${s.name} · prévue le '
              '${localPlanned.day.toString().padLeft(2, '0')}/'
              '${localPlanned.month.toString().padLeft(2, '0')}',
          time: ClinicalFormat.time(planned),
          triggeredAt: planned,
          patient: s.name,
          bed: s.bedLabel,
          duration: today
              ? '—'
              : ClinicalFormat.duration(now.difference(planned)),
          notified: await _responsible(s),
          patientId: s.patient.id,
          admissionId: s.admission.id,
        ),
        s,
      ));
    }
    return items;
  }

  Future<String> _responsible(OpenStay s) async {
    final name = await _reader.shortName(s.admission.responsibleAccountId);
    return name.isEmpty ? 'Équipe de garde' : name;
  }

  Future<String> _examName(String typeId) async {
    final t = await (_db.select(
      _db.examTypes,
    )..where((x) => x.id.equals(typeId))).getSingleOrNull();
    return t?.name ?? 'Examen';
  }

  /// Examens urgents non reçus : ceux du service, ou tous pour le labo.
  Future<List<(AlertItem, OpenStay?)>> _urgentExams(
    List<OpenStay> stays,
    DateTime now,
  ) async {
    final lab = _current.valueOrNull?.permissions.contains('lab.result.write');
    final byPatient = {for (final s in stays) s.patient.id: s};
    final waiting = [ExamStatus.requested.code, ExamStatus.delivered.code];
    final rows =
        await (_db.select(_db.examRequests)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.isUrgent.equals(true) &
                    r.currentStatus.isIn(waiting),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.requestedAt)]))
            .get();
    final items = <(AlertItem, OpenStay?)>[];
    for (final r in rows) {
      final stay = byPatient[r.patientId];
      if (stay == null && lab != true) continue;
      final name = stay?.name ?? await _patientName(r.patientId);
      final bed = stay?.bedLabel ?? '';
      final exam = await _examName(r.examTypeId);
      items.add((
        AlertItem(
          id: '${AlertKind.urgentExam.name}:${r.id}',
          kind: AlertKind.urgentExam,
          title: 'Examen urgent non reçu',
          subtitle: [exam, bed, name].where((x) => x.isNotEmpty).join(' · '),
          time: ClinicalFormat.time(r.requestedAt),
          triggeredAt: r.requestedAt,
          patient: name,
          bed: bed,
          duration: ClinicalFormat.duration(now.difference(r.requestedAt)),
          notified: 'Laboratoire',
          urgent: true,
          patientId: r.patientId,
          admissionId: r.admissionId,
          refId: r.id,
        ),
        stay,
      ));
    }
    return items;
  }

  Future<String> _patientName(String patientId) async {
    final p = await (_db.select(
      _db.patients,
    )..where((x) => x.id.equals(patientId))).getSingleOrNull();
    return p == null ? '' : '${p.lastName} ${p.firstName}'.trim();
  }

  /// Résultats récents des patients du service.
  Future<List<(AlertItem, OpenStay?)>> _results(
    List<OpenStay> stays,
    DateTime now,
  ) async {
    final byPatient = {for (final s in stays) s.patient.id: s};
    final since = now.subtract(_resultWindow).toUtc();
    final rows =
        await (_db.select(_db.examResults).join([
              innerJoin(
                _db.examRequests,
                _db.examRequests.id.equalsExp(_db.examResults.requestId),
              ),
            ])..where(
              _db.examResults.deletedAt.isNull() &
                  _db.examRequests.deletedAt.isNull() &
                  ((_db.examResults.patientId.isIn(byPatient.keys) &
                          _db.examResults.enteredAt.isBiggerOrEqualValue(
                            since,
                          )) |
                      _db.examRequests.requestedBy.equals(_me)),
            ))
            .get();
    final items = <(AlertItem, OpenStay?)>[];
    for (final row in rows) {
      final r = row.readTable(_db.examResults);
      final request = row.readTable(_db.examRequests);
      final s = byPatient[r.patientId];
      final patient = s == null
          ? await (_db.select(
              _db.patients,
            )..where((p) => p.id.equals(r.patientId))).getSingleOrNull()
          : null;
      final name =
          s?.name ??
          (patient == null
              ? 'Patient'
              : '${patient.lastName} ${patient.firstName}'.trim());
      final exam = await _examName(request.examTypeId);
      final abnormal =
          await (_db.select(_db.examResultValues)..where(
                (v) =>
                    v.resultId.equals(r.id) &
                    v.flag.isNotNull() &
                    v.flag.equals('normal').not(),
              ))
              .get();
      final n = abnormal.length;
      items.add((
        AlertItem(
          id: '${AlertKind.result.name}:${r.id}',
          kind: AlertKind.result,
          title: 'Résultat disponible',
          subtitle:
              '$exam · ${s?.bedLabel ?? '—'} · '
              '${n == 0 ? 'réponse disponible' : '$n valeur${n > 1 ? 's' : ''} hors norme'}',
          time: ClinicalFormat.time(r.enteredAt),
          triggeredAt: r.enteredAt,
          patient: name,
          bed: s?.bedLabel ?? '—',
          duration: '—',
          notified: request.requestedBy == _me
              ? 'Moi'
              : (s == null ? 'Demandeur' : await _responsible(s)),
          urgent: false,
          patientId: r.patientId,
          admissionId: request.admissionId,
          refId: r.id,
        ),
        s,
      ));
    }
    return items;
  }

  /// Rappels arrivés à l'heure, pour l'équipe ou pour moi.
  Future<List<(AlertItem, OpenStay?)>> _dueReminders(
    List<OpenStay> stays,
    DateTime now,
  ) async {
    if (stays.isEmpty) return const [];
    final byPatient = {for (final s in stays) s.patient.id: s};
    final roles = await _myRoleIds();
    final rows =
        await (_db.select(_db.reminders)..where(
              (r) =>
                  r.deletedAt.isNull() &
                  r.doneAt.isNull() &
                  r.patientId.isIn(byPatient.keys) &
                  r.dueAt.isSmallerOrEqualValue(now.toUtc()) &
                  (r.recipientKind.equals('unit_team') |
                      r.recipientAccountId.equals(_me) |
                      r.recipientRoleId.isIn(roles)),
            ))
            .get();
    return [
      for (final r in rows)
        (
          AlertItem(
            id: '${AlertKind.reminder.name}:${r.id}',
            kind: AlertKind.reminder,
            title: 'Rappel',
            subtitle: '${r.title} · ${byPatient[r.patientId]!.bedLabel}',
            time: ClinicalFormat.time(r.dueAt),
            triggeredAt: r.dueAt,
            patient: byPatient[r.patientId]!.name,
            bed: byPatient[r.patientId]!.bedLabel,
            duration: ClinicalFormat.duration(now.difference(r.dueAt)),
            notified: r.recipientAccountId == _me ? 'Moi' : 'Équipe de garde',
            patientId: r.patientId,
            admissionId: r.admissionId,
            refId: r.id,
          ),
          byPatient[r.patientId],
        ),
    ];
  }

  Future<List<String>> _myRoleIds() async {
    final rows = await (_db.select(
      _db.accountRoles,
    )..where((r) => r.deletedAt.isNull() & r.accountId.equals(_me))).get();
    return [for (final r in rows) r.roleId];
  }

  Future<String> _myRoleName() async {
    final ids = await _myRoleIds();
    if (ids.isEmpty) return 'Mon rôle';
    final role = await (_db.select(
      _db.roles,
    )..where((r) => r.id.equals(ids.first))).getSingleOrNull();
    return role?.name ?? 'Mon rôle';
  }

  Future<AlertDetailInfo> _detail(
    AlertItem a,
    OpenStay? s,
    DateTime now,
  ) async {
    final facts = <(String, String)>[];
    if (a.kind == AlertKind.notSeen && s != null) {
      final since = s.lastSeenAt ?? s.admission.admittedAt;
      final by = await _lastSeenBy(s);
      final delay = s.unseenDelayMin ?? 0;
      final over = now.difference(since) - Duration(minutes: delay);
      facts.addAll([
        (
          'Dernière visite',
          [
            s.lastSeenAt == null ? 'Aucune' : ClinicalFormat.time(since),
            if (by.isNotEmpty) by,
          ].join(' · '),
        ),
        (
          'Seuil',
          '${ClinicalFormat.duration(Duration(minutes: delay))} · dépassé de '
              '${ClinicalFormat.duration(over)}',
        ),
      ]);
    } else {
      facts.add(('Depuis', a.time));
      if (a.duration != '—') facts.add(('Durée', a.duration));
    }
    facts.add(('Prévenus', a.notified));
    return AlertDetailInfo(
      alert: a,
      patient: s == null ? a.patient : '${s.name} · ${s.bedLabel}',
      priority: s?.priority?.name ?? '—',
      tone: _tone(s?.priority?.tone),
      facts: facts,
    );
  }

  /// Auteur du dernier relevé ou suivi clinique du séjour.
  Future<String> _lastSeenBy(OpenStay s) async {
    final note =
        await (_db.select(_db.clinicalNotes)
              ..where(
                (n) =>
                    n.deletedAt.isNull() &
                    n.admissionId.equals(s.admission.id) &
                    n.kind.isIn(ClinicalSection.values.map((s) => s.code)) &
                    n.writtenAt.isBiggerOrEqualValue(s.admission.admittedAt),
              )
              ..orderBy([(n) => OrderingTerm.desc(n.writtenAt)])
              ..limit(1))
            .getSingleOrNull();
    final reading =
        await (_db.select(_db.vitalReadings)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.patientId.equals(s.patient.id) &
                    r.admissionId.equals(s.admission.id) &
                    r.takenAt.isBiggerOrEqualValue(s.admission.admittedAt),
              )
              ..orderBy([(r) => OrderingTerm.desc(r.takenAt)])
              ..limit(1))
            .getSingleOrNull();
    if (note == null && reading == null) return '';
    final useNote =
        reading == null ||
        (note != null && note.writtenAt.isAfter(reading.takenAt));
    return _reader.shortName(useNote ? note!.createdBy : reading.takenBy);
  }

  Future<ExamReminder> _examReminder(
    AlertItem a,
    int? every,
    DateTime now,
  ) async {
    final r = await (_db.select(
      _db.examRequests,
    )..where((x) => x.id.equals(a.refId!))).getSingle();
    final unit = r.requestingUnitId == null
        ? null
        : await (_db.select(
            _db.units,
          )..where((u) => u.id.equals(r.requestingUnitId!))).getSingleOrNull();
    final elapsed = now.difference(r.requestedAt).inMinutes;
    final count = every == null || every <= 0 ? 0 : elapsed ~/ every;
    return ExamReminder(
      alertId: a.id,
      requestId: r.id,
      wait: a.duration,
      exam: await _examName(r.examTypeId),
      place: [
        unit?.name ?? '',
        a.bed,
        a.patient,
      ].where((x) => x.isNotEmpty).join(' · '),
      detail: [
        'Demandé à ${ClinicalFormat.time(r.requestedAt)}',
        if (count > 0) 'rappel n° $count',
      ].join(' · '),
    );
  }

  Future<void> _remember(
    String type,
    AlertItem a, {
    required DateTime until,
  }) async {
    await _db
        .into(_db.notifications)
        .insertOnConflictUpdate(
          NotificationsCompanion.insert(
            id: '$type:${a.id}:$_me',
            accountId: _me,
            type: type,
            patientId: Value(a.patientId),
            refId: Value(a.id),
            title: a.title,
            body: a.subtitle,
            createdAt: _now().toUtc(),
            readAt: Value(until.toUtc()),
          ),
        );
  }

  Future<void> markSeen(AlertItem a) async {
    final admissionId = a.admissionId;
    if (admissionId == null) {
      throw const AlertActionException('Patient introuvable.');
    }
    final stay = await _reader.stay(admissionId);
    await _writer.insert('clinical_notes', {
      'patient_id': stay.patient.id,
      'admission_id': admissionId,
      'unit_id': stay.admission.unitId,
      'kind': 'seen',
      'content': 'Patient vu',
      'written_at': _now().toUtc(),
    });
    await _remember(_handled, a, until: _now());
    _context.notify(ClinicalChange.data);
  }

  Future<void> open(AlertItem a) async {
    final patientId = a.patientId;
    if (patientId == null) return;
    _context.openPatient(patientId, admissionId: a.admissionId);
    if (a.kind == AlertKind.result) {
      await _remember(_handled, a, until: _now());
      _context.notify(ClinicalChange.data);
    }
  }

  Future<void> receiveExam(ExamReminder reminder) async {
    final r = await (_db.select(
      _db.examRequests,
    )..where((x) => x.id.equals(reminder.requestId))).getSingleOrNull();
    if (r == null || !ExamStatus.fromCode(r.currentStatus).isOpen) {
      throw const AlertActionException("Cette demande n'est plus en attente.");
    }
    final at = _now().toUtc();
    await _writer.transaction(() async {
      await _writer.insert('exam_request_events', {
        'request_id': r.id,
        'event': ExamStatus.received.code,
        'at': at,
        'by_account_id': _me,
      });
      await _writer.update('exam_requests', r.id, {
        'current_status': ExamStatus.received.code,
      });
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> snooze(String alertId, int minutes) async {
    final data = await readData(alertId);
    final a = data.alerts.where((x) => x.id == alertId).firstOrNull;
    if (a == null) return;
    await _remember(_snoozed, a, until: _now().add(Duration(minutes: minutes)));
    _context.notify(ClinicalChange.data);
  }

  Future<void> createReminder({
    String? admissionId,
    required String text,
    required DateTime dueAt,
    required int? repeatMin,
    required ReminderRecipient recipient,
  }) async {
    final target = admissionId ?? _context.admissionId;
    final unit = await _reader.activeUnit();
    final stays = unit == null
        ? <OpenStay>[]
        : await _reader.openStays(unit.id);
    final stay = stays.where((s) => s.admission.id == target).firstOrNull;
    if (stay == null) {
      throw const AlertActionException(
        'Choisissez un patient hospitalisé dans ce service.',
      );
    }
    final roles = recipient == ReminderRecipient.myRole
        ? await _myRoleIds()
        : const <String>[];
    await _writer.insert('reminders', {
      'patient_id': stay.patient.id,
      'admission_id': stay.admission.id,
      'title': text,
      'due_at': dueAt.toUtc(),
      'repeat_min': repeatMin,
      'recipient_kind': switch (recipient) {
        ReminderRecipient.team => 'unit_team',
        ReminderRecipient.me => 'account',
        ReminderRecipient.myRole => 'role',
      },
      'recipient_account_id': recipient == ReminderRecipient.me ? _me : null,
      'recipient_role_id': roles.firstOrNull,
    });
    _context.notify(ClinicalChange.data);
  }

  /// Table strictement locale : aucune opération dans `ops`.
  /// L'identifiant ne dépend pas du compte connecté.
  Future<void> setDeviceSetting(String key, bool enabled) async {
    if (!_deviceLabels.containsKey(key)) {
      throw const AlertActionException('Réglage de cet appareil inconnu.');
    }
    await _db
        .into(_db.notifications)
        .insertOnConflictUpdate(
          NotificationsCompanion.insert(
            id: '$_deviceSetting:$key',
            accountId: '',
            type: _deviceSetting,
            refId: Value(key),
            title: _deviceLabels[key]!,
            body: '$enabled',
            createdAt: _now().toUtc(),
          ),
        );
    _context.notify(ClinicalChange.data);
  }

  Future<void> setRule(String ruleId, bool enabled) async {
    await _writer.update('alert_rules', ruleId, {'enabled': enabled});
    _context.notify(ClinicalChange.data);
  }
}
