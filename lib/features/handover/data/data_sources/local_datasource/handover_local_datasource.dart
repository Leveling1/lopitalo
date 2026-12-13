import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';

/// Action refusée par l'état des données.
class HandoverActionException implements Exception {
  const HandoverActionException(this.message);

  final String message;
}

/// Base locale de la feature « Transmissions ».
class HandoverLocalDataSource {
  HandoverLocalDataSource({
    required DatabaseManager manager,
    required LocalWriter writer,
    required ClinicalReader reader,
    required ClinicalContext context,
    required CurrentAccountHolder current,
    required LocalSessionStore sessions,
    DateTime Function()? now,
  }) : _manager = manager,
       _writer = writer,
       _reader = reader,
       _context = context,
       _current = current,
       _sessions = sessions,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final LocalWriter _writer;
  final ClinicalReader _reader;
  final ClinicalContext _context;
  final CurrentAccountHolder _current;
  final LocalSessionStore _sessions;
  final DateTime Function() _now;

  AppDatabase get _db => _manager.db;

  /// Genres de notes montrées dans le fil d'un patient.
  static const _threadKinds = ['handover', 'bed_change'];

  /// Recipient : toute l'équipe du service, ou un compte.
  static const _team = 'unit_team';
  static const _account = 'account';

  /// Garde en cours : (jour ?, début, fin), d'après les heures réglées par
  /// l'établissement.
  Future<(bool, DateTime, DateTime)> _shift(DateTime now) async {
    final dayStart = await _sessions.intSetting('care.day_shift_start_hour', 6);
    final nightStart = await _sessions.intSetting(
      'care.night_shift_start_hour',
      18,
    );
    final local = now.toLocal();
    DateTime at(DateTime d, int h) => DateTime(d.year, d.month, d.day, h);
    final today = DateTime(local.year, local.month, local.day);
    if (local.hour >= dayStart && local.hour < nightStart) {
      return (true, at(today, dayStart), at(today, nightStart));
    }
    final start = local.hour >= nightStart
        ? at(today, nightStart)
        : at(today.subtract(const Duration(days: 1)), nightStart);
    final end = at(start.add(const Duration(days: 1)), dayStart);
    return (false, start, end);
  }

  Future<HandoverData> readData() async {
    final now = _now();
    final (day, start, end) = await _shift(now);
    final unit = await _reader.activeUnit();
    final stays = unit == null
        ? const <OpenStay>[]
        : await _reader.openStays(unit.id);
    final byPatient = {for (final s in stays) s.patient.id: s};
    final reminders = await _reminders(byPatient.keys.toList());
    final todo = <CareTask>[];
    final done = <CareTask>[];
    for (final r in reminders) {
      final stay = byPatient[r.patientId]!;
      final where = '${stay.bedLabel} · ${stay.name}';
      if (r.doneAt == null) {
        todo.add(
          CareTask(
            r.title,
            where,
            ClinicalFormat.time(r.dueAt),
            id: r.id,
            patientId: r.patientId,
            admissionId: r.admissionId,
            late: r.dueAt.isBefore(now),
          ),
        );
      } else if (!r.doneAt!.isBefore(start)) {
        final by = await _reader.shortName(r.doneBy);
        done.add(
          CareTask(
            r.title,
            '${stay.bedLabel}${by.isEmpty ? '' : ' · par $by'}',
            ClinicalFormat.time(r.doneAt!),
            id: r.id,
            patientId: r.patientId,
            admissionId: r.admissionId,
            done: true,
          ),
        );
      }
    }
    final patientId = _context.patientId;
    final open = patientId == null ? null : byPatient[patientId];
    final hour = now.toLocal().add(const Duration(hours: 1));
    final nextHour = DateTime(hour.year, hour.month, hour.day, hour.hour + 1);
    final relay = await _relay(stays, start);
    return HandoverData(
      patient: patientId == null
          ? ''
          : open != null
          ? '${open.name} · ${open.bedLabel}'
          : await _patientName(patientId),
      shift: day ? 'Garde de jour' : 'Garde de nuit',
      shiftDate: ClinicalFormat.dayMonth(start),
      service: unit?.name ?? '',
      notes: patientId == null ? const [] : await _thread(patientId),
      todo: todo,
      recentDone: done.reversed.toList(),
      relayTitle: 'Relève de garde',
      relayShift:
          '${day ? 'Jour → nuit' : 'Nuit → jour'} · ${ClinicalFormat.time(end)}',
      relayIntro:
          "À lire par l'équipe de ${day ? 'nuit' : 'jour'}. Les patients "
          "prioritaires d'abord.",
      relayCount: relay.length,
      relayTotal: stays.length,
      relay: relay,
      taskTimes: ['Dans 1 h', ClinicalFormat.time(nextHour), 'Fin de garde'],
      taskTime: 1,
      taskDueTimes: [hour, nextHour, end],
      recipients: const ['Équipe de garde', 'Moi'],
    );
  }

  /// Tâches des patients du service, et celles du compte connecté.
  Future<List<ReminderRow>> _reminders(List<String> patientIds) async {
    final me = _current.valueOrNull?.accountId ?? '';
    final rows =
        await (_db.select(_db.reminders)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.patientId.isIn(patientIds) &
                    (r.recipientKind.equals(_team) |
                        r.recipientAccountId.equals(me)),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.dueAt)]))
            .get();
    return rows;
  }

  Future<String> _patientName(String patientId) async {
    final p = await (_db.select(
      _db.patients,
    )..where((x) => x.id.equals(patientId))).getSingle();
    return '${p.lastName} ${p.firstName}'.trim();
  }

  static String _initials(String name) {
    final parts = name.split(' ').where((w) => w.isNotEmpty).toList();
    return parts.take(2).map((w) => w[0].toUpperCase()).join();
  }

  /// Fil du patient : notes et tâches créées, la plus récente d'abord.
  Future<List<HandoverNote>> _thread(String patientId) async {
    final notes =
        await (_db.select(_db.clinicalNotes)
              ..where(
                (n) =>
                    n.deletedAt.isNull() &
                    n.patientId.equals(patientId) &
                    n.kind.isIn(_threadKinds),
              )
              ..orderBy([(n) => OrderingTerm.desc(n.createdAt)])
              ..limit(30))
            .get();
    final tasks =
        await (_db.select(_db.reminders)
              ..where(
                (r) => r.deletedAt.isNull() & r.patientId.equals(patientId),
              )
              ..orderBy([(r) => OrderingTerm.desc(r.createdAt)])
              ..limit(30))
            .get();
    // Tri par date d'enregistrement ; l'heure montrée est celle écrite.
    final items = <(DateTime, DateTime, String?, String, String?)>[
      for (final n in notes)
        (n.createdAt, n.writtenAt, n.createdBy, n.content, null),
      for (final r in tasks)
        (
          r.createdAt,
          r.createdAt,
          r.createdBy,
          r.title,
          ClinicalFormat.time(r.dueAt),
        ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return [
      for (final (_, at, by, text, task) in items)
        await _note(at, by, text, task),
    ];
  }

  Future<HandoverNote> _note(
    DateTime at,
    String? by,
    String text,
    String? task,
  ) async {
    final author = await _reader.fullName(by);
    return HandoverNote(
      _initials(author),
      author.isEmpty ? '—' : author,
      ClinicalFormat.time(at),
      text,
      task: task,
    );
  }

  /// Relève : les patients prioritaires ou à surveiller, et ceux qui ont
  /// une note pendant la garde. Les priorités d'abord.
  Future<List<RelayEntry>> _relay(List<OpenStay> stays, DateTime since) async {
    final entries = <(int, RelayEntry)>[];
    for (final s in stays) {
      final note =
          await (_db.select(_db.clinicalNotes)
                ..where(
                  (n) =>
                      n.deletedAt.isNull() &
                      n.admissionId.equals(s.admission.id) &
                      n.kind.equals('handover') &
                      n.writtenAt.isBiggerOrEqualValue(since.toUtc()),
                )
                ..orderBy([(n) => OrderingTerm.desc(n.writtenAt)])
                ..limit(1))
              .getSingleOrNull();
      final tone = _tone(s.priority?.tone);
      if (note == null && tone == PriorityTone.standard) continue;
      entries.add((
        tone == PriorityTone.urgent
            ? 0
            : tone == PriorityTone.watch
            ? 1
            : 2,
        RelayEntry(
          s.bedLabel,
          s.name,
          s.priority?.name ?? '—',
          tone,
          note?.content ?? (s.diagnosis.isEmpty ? '—' : s.diagnosis),
        ),
      ));
    }
    entries.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.bed.compareTo(b.$2.bed);
    });
    return [for (final (_, e) in entries) e];
  }

  static PriorityTone _tone(String? code) => PriorityTone.values.firstWhere(
    (t) => t.name == code,
    orElse: () => PriorityTone.standard,
  );

  Future<OpenStay> _openStay() async {
    final admissionId = _context.admissionId;
    if (admissionId == null) {
      throw const HandoverActionException(
        "Ouvrez d'abord la fiche d'un patient.",
      );
    }
    return _reader.stay(admissionId);
  }

  Future<void> addNote(String text) async {
    final stay = await _openStay();
    await _writer.insert('clinical_notes', {
      'patient_id': stay.patient.id,
      'admission_id': stay.admission.id,
      'unit_id': stay.admission.unitId,
      'kind': 'handover',
      'content': text,
      'written_at': _now().toUtc(),
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> addTask(String text, DateTime dueAt, bool forMe) async {
    final stay = await _openStay();
    await _writer.insert('reminders', {
      'patient_id': stay.patient.id,
      'admission_id': stay.admission.id,
      'title': text,
      'due_at': dueAt.toUtc(),
      'recipient_kind': forMe ? _account : _team,
      'recipient_account_id': forMe ? _current.value.accountId : null,
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> setTaskDone(String taskId, bool done) async {
    final task = await (_db.select(
      _db.reminders,
    )..where((r) => r.id.equals(taskId))).getSingle();
    final now = _now();
    await _writer.transaction(() async {
      await _writer.update('reminders', taskId, {
        'done_at': done ? now.toUtc() : null,
        'done_by': done ? _current.value.accountId : null,
      });
      // Tâche répétée : la suivante est créée à la prochaine heure prévue.
      final every = task.repeatMin;
      if (!done || task.doneAt != null || every == null || every <= 0) return;
      var next = task.dueAt.add(Duration(minutes: every));
      while (!next.isAfter(now)) {
        next = next.add(Duration(minutes: every));
      }
      await _writer.insert('reminders', {
        'patient_id': task.patientId,
        'admission_id': task.admissionId,
        'title': task.title,
        'due_at': next.toUtc(),
        'repeat_min': every,
        'recipient_kind': task.recipientKind,
        'recipient_account_id': task.recipientAccountId,
        'recipient_role_id': task.recipientRoleId,
      });
    });
    _context.notify(ClinicalChange.data);
  }

  void openTask(CareTask task) =>
      _context.openPatient(task.patientId, admissionId: task.admissionId);
}
