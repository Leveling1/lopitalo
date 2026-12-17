import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/clinical/exam_status.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/database/app_database.dart' hide PatientRow;
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/database/services/service_field_store.dart';
import 'package:lopitalo/core/database/services/surveillance_profile_store.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/entities/service_followup_fields.dart';
import 'package:lopitalo/features/ward/domain/entities/location_order.dart';

import 'clinical_followup_store.dart';
import 'patient_transmissions_reader.dart';
import 'pediatric_admission_store.dart';

/// Action refusée par l'état des données (plus de lit libre…).
class PatientActionException implements Exception {
  const PatientActionException(this.message);

  final String message;
}

/// Base locale de la feature « Patients ».
class PatientsLocalDataSource {
  PatientsLocalDataSource({
    required DatabaseManager manager,
    required LocalWriter writer,
    required ClinicalReader reader,
    required ClinicalContext context,
    required DeviceContextHolder device,
    required CurrentAccountHolder current,
    required LocalSessionStore sessions,
    DateTime Function()? now,
  }) : _manager = manager,
       _writer = writer,
       _reader = reader,
       _context = context,
       _device = device,
       _current = current,
       _sessions = sessions,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final LocalWriter _writer;
  final ClinicalReader _reader;
  final ClinicalContext _context;
  final DeviceContextHolder _device;
  final CurrentAccountHolder _current;
  final LocalSessionStore _sessions;
  final DateTime Function() _now;

  AppDatabase get _db => _manager.db;

  static const _sexes = ['Homme', 'Femme'];
  static const _sexCodes = ['M', 'F'];

  /// [admissionId] : séjour affiché ; par défaut, le dossier ouvert.
  Future<PatientsData> readData([
    String? admissionId,
    PatientScope? scope,
  ]) async {
    final now = _now();
    final unit = await _reader.activeUnit();
    final available = await _reader.careUnits();
    final units = scope?.unitId != null
        ? available.where((u) => u.id == scope!.unitId).toList()
        : scope?.hospital == true
        ? available
        : [if (unit != null) unit];
    final stays = <OpenStay>[];
    final filter = scope ?? PatientScope();
    final local = now.toLocal();
    final start = DateTime(local.year, local.month, local.day);
    final end = DateTime(local.year, local.month, local.day + 1);
    for (final u in units) {
      if (filter.period.isEmpty) {
        stays.addAll(await _reader.openStays(u.id));
        continue;
      }
      final admissions =
          await (_db.select(_db.admissions)
                ..where((a) {
                  final date = filter.period == 'discharges'
                      ? a.dischargedAt
                      : a.admittedAt;
                  return a.deletedAt.isNull() &
                      a.unitId.equals(u.id) &
                      a.dischargedAt.isNull() &
                      date.isBiggerOrEqualValue(start.toUtc()) &
                      date.isSmallerThanValue(end.toUtc());
                })
                ..orderBy([(a) => OrderingTerm.desc(a.admittedAt)]))
              .get();
      for (final a in admissions) {
        if (filter.includes(a.admittedAt, a.dischargedAt, now)) {
          stays.add(await _reader.stay(a.id));
        }
      }
    }
    final rows = [for (final s in stays) await _row(s, now)]
      ..sort(PatientRow.compare);
    final archives = [for (final u in units) ...await _archives(u.id, filter)];
    final selectedId = admissionId ?? _context.admissionId;
    var selected = stays.where((s) => s.admission.id == selectedId).firstOrNull;
    // Filtre sur un service interdit : aucun dossier.
    if (selected == null && selectedId != null && units.isNotEmpty) {
      // Dossier ouvert hors du filtre affiché : le montrer, lui. Jamais un
      // autre patient à sa place.
      final known = await (_db.select(
        _db.admissions,
      )..where((a) => a.id.equals(selectedId))).getSingleOrNull();
      if (known != null && available.any((u) => u.id == known.unitId)) {
        selected = await _reader.stay(selectedId);
      }
    } else {
      selected ??= stays.firstOrNull;
    }
    final file = selected == null
        ? null
        : await _file(
            selected,
            available.firstWhere((u) => u.id == selected!.admission.unitId),
            now,
          );
    return PatientsData(
      listTitle: filter.period.isEmpty ? 'Patients' : filter.label,
      showArchives: filter.archived,
      services: [for (final u in available) (u.id, u.name)],
      selectedService: scope?.unitId ?? '',
      service: scope?.unitId != null
          ? units.firstOrNull?.name ?? ''
          : scope?.hospital == true
          ? 'Tout l’hôpital'
          : unit?.name ?? '',
      filters: [
        (scope?.label ?? 'Hospitalisés', stays.length),
        ('Sortis', archives.length),
      ],
      patients: rows,
      transmissions: await readPatientTransmissions(
        _db,
        rows,
        _current.value.accountId,
      ),
      selected: file,
      admission: await _draft(unit),
      archiveCount: archives.length,
      archiveMonths: [filter.period == 'discharges' ? 'Aujourd’hui' : 'Tous'],
      archiveTitle: 'Séjours terminés',
      archiveMeta: '${archives.length} séjour${archives.length > 1 ? 's' : ''}',
      archives: archives,
    );
  }

  Future<PatientRow> _row(OpenStay s, DateTime now) async {
    final latest = await _reader.latestReading(s.patient.id);
    final temp = latest == null
        ? null
        : latest.$2
              .where((v) => ServiceField.fieldCode(v.parameter.code) == 'temp')
              .firstOrNull;
    final (label, tone) = _priority(s.priority);
    return PatientRow(
      admissionId: s.admission.id,
      bed: s.bedLabel,
      name: s.name,
      priority: label,
      priorityOrder: s.priority?.sortOrder ?? -1,
      tone: tone,
      // La colonne « Motif » montre le séjour, pas le diagnostic du patient.
      diagnosis: s.admission.reason ?? '',
      day: ClinicalFormat.stayDay(s.admission.admittedAt, now),
      temperature: temp == null
          ? '—'
          : ServiceField.isMeasurementVersion(temp.parameter.code)
          ? temp.text
          : ClinicalFormat.number(temp.value.valueNum ?? 0, 1),
      feverish: temp?.flag?.isAlert ?? false,
    );
  }

  Future<PatientFile> _file(OpenStay s, UnitRow unit, DateTime now) async {
    final a = s.admission;
    final p = s.patient;
    final (label, tone) = _priority(s.priority);
    final latest = await _reader.latestReading(p.id);
    final vitalLabels = latest == null
        ? const <String, ServiceField>{}
        : await ServiceFieldStore(
            _db,
            _writer,
          ).overrides(a.unitId, a.establishmentId, ServiceFieldKind.vital);
    final doctor = await _reader.fullName(a.responsibleAccountId);
    final identity = [
      if (p.birthDate != null) ClinicalFormat.age(p.birthDate!, now),
      if (ClinicalFormat.sex(p.sex).isNotEmpty) ClinicalFormat.sex(p.sex),
    ].join(' · ');
    final seenFor = now.difference(s.lastSeenAt ?? a.admittedAt);
    final delay = s.unseenDelayMin;
    final note = await _lastNote(p.id);
    final fields = await _followupFields(a);
    final history = await ClinicalFollowupStore(
      _db,
      _reader,
    ).read(a.id, fields);
    final latestBySection = <String, ClinicalEntry>{};
    for (final entry in history) {
      latestBySection.putIfAbsent(entry.section.code, () => entry);
    }
    final sheets = <String, List<ClinicalEntry>>{};
    for (final entry in history) {
      sheets.putIfAbsent(entry.sheetId, () => []).add(entry);
    }
    final statuses =
        await (_db.select(_db.admissionStatuses)
              ..where((x) => x.deletedAt.isNull() & x.baseState.equals('ended'))
              ..orderBy([(x) => OrderingTerm.asc(x.sortOrder)]))
            .get();
    return PatientFile(
      admissionDetails: await PediatricAdmissionStore(_db, _writer).details(p),
      medicalHistory: await _medicalHistory(p.id),
      archived: a.dischargedAt != null,
      priorityId: a.priorityLevelId,
      priorityLevels:
          (_current.valueOrNull?.can(Permissions.patientAdmit) ?? false)
          ? [for (final l in await _levels()) l.$2]
          : const [],
      editInput:
          a.dischargedAt == null &&
              (_current.valueOrNull?.can(Permissions.patientAdmit) ?? false)
          ? PatientEditInput(
              allowUnknownSex: p.sex == null,
              admissionId: a.id,
              lastName: p.lastName,
              firstName: p.firstName,
              sex: _sexCodes.indexOf(p.sex ?? ''),
              age: _age(p.birthDate, now),
              contactPhone: p.contactPhone,
              reason: a.reason ?? '',
              history: (await _freeHistory(p.id))?.label ?? '',
            )
          : null,
      canAddClinical:
          a.dischargedAt == null &&
          (_current.valueOrNull?.can(Permissions.notesWrite) ?? false),
      clinicalSections: [
        for (final field in fields)
          if (field.enabled) ClinicalSection(field.code, field.label),
      ],
      clinicalHistory: history,
      clinicalSheets: [
        for (final sheet in sheets.entries)
          ClinicalFollowupSheetData(
            sheet.key,
            sheet.value.first.date,
            sheet.value,
          ),
      ],
      clinicalSummary: [
        for (final code in [
          for (final field in fields)
            if (field.enabled) field.code,
          ClinicalSection.priority.code,
        ])
          if (latestBySection[code] case final entry?) entry,
      ],
      patientId: p.id,
      admissionId: a.id,
      unseen: delay != null && seenFor.inMinutes >= delay,
      name: s.name,
      bed: s.bedLabel,
      service: unit.name,
      fileNumber: p.fileNumber ?? '${p.provisionalNumber} · provisoire',
      priority: label,
      tone: tone,
      tags: [if (identity.isNotEmpty) identity, if (doctor.isNotEmpty) doctor],
      diagnosis: a.reason ?? '',
      stay: _stay(a, now),
      alarm: 'Non vu depuis ${ClinicalFormat.duration(seenFor)}',
      alarmDetail: delay == null
          ? "Pas d'alarme"
          : 'Alarme à ${ClinicalFormat.duration(Duration(minutes: delay))}',
      readingTime: latest == null
          ? '—'
          : ClinicalFormat.moment(latest.$1.takenAt, now),
      readingBy: latest == null
          ? 'Aucun relevé'
          : await _reader.shortName(latest.$1.takenBy),
      vitals: [
        for (final v in latest?.$2 ?? const <ShownVital>[])
          VitalReading(
            vitalLabels[ServiceField.fieldCode(v.parameter.code)]?.label ??
                v.parameter.name,
            v.parameter.valueType == 'pair'
                ? '${v.text} ${v.parameter.unit ?? ''}'.trim()
                : v.text,
            v.flag?.label() ?? '',
            alert: v.flag?.isAlert ?? false,
          ),
      ],
      exams: await _openExams(p.id, now),
      noteMeta: note?.$1 ?? '',
      note: note?.$2 ?? 'Aucune transmission pour ce séjour.',
      dischargeKinds: [for (final x in statuses) x.label],
      dischargeDate: ClinicalFormat.dateTime(now),
    );
  }

  /// Allergies d'abord : c'est ce qui met le patient en danger.
  Future<List<(String, String)>> _medicalHistory(String patientId) async {
    final allergies =
        await (_db.select(_db.allergies)
              ..where((a) => a.patientId.equals(patientId))
              ..where((a) => a.deletedAt.isNull())
              ..orderBy([(a) => OrderingTerm.asc(a.createdAt)]))
            .get();
    final history =
        await (_db.select(_db.medicalHistory)
              ..where((h) => h.patientId.equals(patientId))
              ..where((h) => h.deletedAt.isNull())
              ..orderBy([(h) => OrderingTerm.asc(h.createdAt)]))
            .get();
    return [
      for (final a in allergies)
        (
          'Allergie',
          [a.substance, if (a.reaction != null) a.reaction!].join(' · '),
        ),
      for (final h in history)
        ('À savoir', [h.label, if (h.details != null) h.details!].join(' · ')),
    ];
  }

  Stay _stay(AdmissionRow a, DateTime now) {
    final end = a.dischargedAt ?? now;
    final elapsed = ClinicalFormat.calendarDays(a.admittedAt, end);
    final planned = a.dischargedAt ?? a.plannedDischargeAt;
    final total = planned == null
        ? elapsed + 1
        : ClinicalFormat.calendarDays(a.admittedAt, planned) + 1;
    final days = total < elapsed + 1 ? elapsed + 1 : total;
    return Stay(
      hasPlannedEnd: planned != null,
      start: ClinicalFormat.dayMonth(a.admittedAt),
      end: planned == null ? '—' : ClinicalFormat.dayMonth(planned),
      days: days,
      today: elapsed + 0.5,
      todayLabel: a.dischargedAt == null
          ? "Aujourd'hui · ${ClinicalFormat.stayDay(a.admittedAt, now)}"
          : 'Sorti le ${ClinicalFormat.dayMonth(end)}',
      events: const [],
    );
  }

  Future<List<(String, String, String)>> _openExams(
    String patientId,
    DateTime now,
  ) async {
    final requests =
        await (_db.select(_db.examRequests)
              ..where(
                (r) => r.deletedAt.isNull() & r.patientId.equals(patientId),
              )
              ..orderBy([(r) => OrderingTerm.desc(r.requestedAt)])
              ..limit(5))
            .get();
    final types = {
      for (final t in await _db.select(_db.examTypes).get()) t.id: t.name,
    };
    return [
      for (final r in requests)
        if (ExamStatus.fromCode(r.currentStatus) case final status)
          (
            types[r.examTypeId] ?? 'Examen',
            [
              if (r.isUrgent) 'Urgent',
              'demandé ${ClinicalFormat.moment(r.requestedAt, now)}',
            ].join(' · '),
            status.isOpen ? 'En attente' : status.label,
          ),
    ];
  }

  Future<(String, String)?> _lastNote(String patientId) async {
    final note =
        await (_db.select(_db.clinicalNotes)
              ..where(
                (n) =>
                    n.deletedAt.isNull() &
                    n.patientId.equals(patientId) &
                    n.kind.isNotIn([
                      'seen',
                      ...ClinicalSection.values.map((s) => s.code),
                    ]),
              )
              ..orderBy([(n) => OrderingTerm.desc(n.writtenAt)])
              ..limit(1))
            .getSingleOrNull();
    if (note == null) return null;
    final by = await _reader.fullName(note.createdBy);
    return (
      [
        by,
        ClinicalFormat.moment(note.writtenAt, _now()),
      ].where((x) => x.isNotEmpty).join(' · '),
      note.content,
    );
  }

  Future<List<ArchivedStay>> _archives(
    String unitId,
    PatientScope filter,
  ) async {
    final now = _now().toLocal();
    final start = DateTime(now.year, now.month, now.day).toUtc();
    final end = DateTime(now.year, now.month, now.day + 1).toUtc();
    final ended =
        await (_db.select(_db.admissions)
              ..where(
                (a) =>
                    a.deletedAt.isNull() &
                    a.dischargedAt.isNotNull() &
                    a.unitId.equals(unitId) &
                    (filter.period == 'discharges'
                        ? a.dischargedAt.isBiggerOrEqualValue(start) &
                              a.dischargedAt.isSmallerThanValue(end)
                        : const Constant(true)),
              )
              ..orderBy([(a) => OrderingTerm.desc(a.dischargedAt)])
              ..limit(200))
            .get();
    final statuses = {
      for (final s in await _db.select(_db.admissionStatuses).get())
        s.id: s.label,
    };
    return [
      for (final a in ended)
        if (await (_db.select(
              _db.patients,
            )..where((p) => p.id.equals(a.patientId))).getSingle()
            case final p)
          ArchivedStay(
            '${p.lastName} ${p.firstName}',
            a.reason ?? '',
            '${ClinicalFormat.dayMonth(a.admittedAt)} → '
                '${ClinicalFormat.dayMonth(a.dischargedAt!)}',
            '${ClinicalFormat.calendarDays(a.admittedAt, a.dischargedAt!) + 1} j',
            statuses[a.statusId] ?? a.dischargeSummary ?? '',
            admissionId: a.id,
          ),
    ];
  }

  Future<AdmissionDraft> _draft(UnitRow? unit) async {
    final bed = unit == null ? null : await _freeBed(unit.id);
    final room = bed == null
        ? null
        : await (_db.select(
            _db.rooms,
          )..where((r) => r.id.equals(bed.roomId))).getSingleOrNull();
    final levels = await _levels();
    final account = _current.valueOrNull;
    final profile = await SurveillanceProfileStore(_db, _writer).forUnit(unit);
    return AdmissionDraft(
      pediatric: profile.pediatricAdmission,
      bedId: bed?.id,
      serviceId: unit?.id ?? '',
      bed: bed?.label ?? '—',
      bedPlace: [room?.name, unit?.name].whereType<String>().join(' · '),
      lastName: '',
      firstName: '',
      sexes: _sexes,
      sex: 0,
      age: '',
      fileNumber: '${await _nextProvisional()} · provisoire',
      reason: '',
      levels: [for (final l in levels) l.$2],
      level: levels.indexWhere((l) => l.$1.isDefault).clamp(0, 99),
      doctor: account == null ? '' : await _reader.fullName(account.accountId),
    );
  }

  Future<List<(PriorityLevelRow, PriorityLevel)>> _levels() async {
    final rows =
        await (_db.select(_db.priorityLevels)
              ..where((l) => l.deletedAt.isNull())
              ..orderBy([(l) => OrderingTerm.asc(l.sortOrder)]))
            .get();
    return [
      for (final l in rows)
        (
          l,
          PriorityLevel(
            l.name,
            _tone(l.tone),
            l.defaultUnseenDelayMin == null
                ? "Pas d'alarme"
                : 'Alarme si non vu depuis '
                      '${ClinicalFormat.duration(Duration(minutes: l.defaultUnseenDelayMin!))}',
            id: l.id,
          ),
        ),
    ];
  }

  /// Lit choisi sur le plan s'il est libre, sinon le premier lit libre.
  Future<BedRow?> _freeBed(String unitId) async {
    final rooms =
        await (_db.select(_db.rooms)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.archivedAt.isNull() &
                    r.unitId.equals(unitId),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.sortOrder)]))
            .get();
    rooms.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : compareLocationLabels(a.name, b.name);
    });
    final occupied = await _occupiedBedIds();
    final free = <BedRow>[];
    for (final room in rooms) {
      final beds =
          await (_db.select(_db.beds)
                ..where(
                  (b) =>
                      b.deletedAt.isNull() &
                      b.archivedAt.isNull() &
                      b.status.equals('in_service') &
                      b.roomId.equals(room.id) &
                      b.id.isNotIn(occupied),
                )
                ..orderBy([(b) => OrderingTerm.asc(b.sortOrder)]))
              .get();
      beds.sort((a, b) => compareLocationLabels(a.label, b.label));
      free.addAll(beds);
    }
    return free.where((b) => b.id == _context.bedId).firstOrNull ??
        free.firstOrNull;
  }

  Future<Set<String>> _occupiedBedIds() async {
    final open = await (_db.select(
      _db.admissions,
    )..where((a) => a.deletedAt.isNull() & a.dischargedAt.isNull())).get();
    return {
      for (final a in open)
        if (await _reader.currentBed(a.id) case final bed?) bed.id,
    };
  }

  /// `P-A3-0042` : code de l'appareil et compteur de ses patients.
  Future<String> _nextProvisional() async {
    final device = _device.value;
    final count =
        await (_db.selectOnly(_db.patients)
              ..addColumns([_db.patients.id.count()])
              ..where(_db.patients.deviceId.equals(device.deviceId)))
            .map((r) => r.read(_db.patients.id.count()) ?? 0)
            .getSingle();
    return 'P-${device.deviceCode}-${(count + 1).toString().padLeft(4, '0')}';
  }

  /// Ouvre un dossier et trace sa consultation. [keepCurrent] : sans jamais
  /// remplacer celui qui est déjà ouvert, sinon une note ou un examen pourrait
  /// partir dans le dossier d'un autre patient.
  /// Renvoie le séjour réellement ouvert.
  Future<String?> openFile(String? shown, {bool keepCurrent = false}) async {
    final admissionId = keepCurrent ? _context.admissionId ?? shown : shown;
    if (admissionId == null) return null;
    final patientId = (await _reader.stay(admissionId)).patient.id;
    _context.openPatient(patientId, admissionId: admissionId);
    final account = _current.value.accountId;
    final mergeMin = await _sessions.intSetting(
      'security.access_log_merge_min',
      30,
    );
    final since = _now().toUtc().subtract(Duration(minutes: mergeMin));
    final recent =
        await (_db.select(_db.recordAccessLogs)
              ..where(
                (l) =>
                    l.patientId.equals(patientId) &
                    l.accountId.equals(account) &
                    l.context.equals('file') &
                    l.openedAt.isBiggerOrEqualValue(since),
              )
              ..limit(1))
            .getSingleOrNull();
    if (recent == null) {
      await _writer.logAccess(
        patientId: patientId,
        admissionId: admissionId,
        context: 'file',
      );
    }
    return admissionId;
  }

  Future<String> admit(NewAdmission input) async {
    final unit = await _reader.activeUnit();
    if (unit == null) {
      throw const PatientActionException('Aucun service de soins.');
    }
    final bed = await _freeBed(unit.id);
    if (bed == null) {
      throw const PatientActionException(
        'Plus aucun lit libre dans ce service.',
      );
    }
    final now = _now().toUtc();
    final levels = await _levels();
    final level = levels.isEmpty
        ? null
        : levels[input.levelIndex.clamp(0, levels.length - 1)].$1;
    final activeStatus =
        await (_db.select(_db.admissionStatuses)
              ..where(
                (s) => s.deletedAt.isNull() & s.baseState.equals('active'),
              )
              ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)])
              ..limit(1))
            .getSingleOrNull();
    final age = int.tryParse(input.age.trim());
    final account = _current.value.accountId;
    final provisional = await _nextProvisional();
    late String admissionId;
    await _writer.transaction(() async {
      final patientId = await _writer.insert('patients', {
        'provisional_number': provisional,
        'last_name': input.lastName.trim(),
        'first_name': input.firstName.trim(),
        'sex': input.sex < 0
            ? null
            : _sexCodes[input.sex.clamp(0, _sexCodes.length - 1)],
        'birth_date': input.birthDate == null
            ? (age == null ? null : DateTime.utc(now.year - age))
            : DateTime.utc(
                input.birthDate!.year,
                input.birthDate!.month,
                input.birthDate!.day,
              ),
        'birth_date_estimated': input.birthDate == null && age != null,
        'contact_name': input.pediatric?.contactName.trim(),
        'contact_phone': input.contactPhone,
      });
      if (input.pediatric != null) {
        await PediatricAdmissionStore(
          _db,
          _writer,
        ).save(patientId, unit, input.pediatric!);
      }
      if (input.history.trim().isNotEmpty) {
        await _writer.insert('medical_history', {
          'patient_id': patientId,
          'category': 'medical',
          'label': input.history.trim(),
        });
      }
      admissionId = await _writer.insert('admissions', {
        'patient_id': patientId,
        'unit_id': unit.id,
        'admitted_at': now,
        'admitted_by': account,
        'responsible_account_id': account,
        'reason': input.reason.trim(),
        'priority_level_id': level?.id,
        'planned_discharge_at': input.plannedDischargeAt?.toUtc(),
        'status_id': activeStatus?.id,
      });
      await _writer.insert('bed_assignments', {
        'admission_id': admissionId,
        'bed_id': bed.id,
        'started_at': now,
        'assigned_by': account,
      });
    });
    _context.bedId = null;
    // Le nouveau dossier d'abord : les écrans relisent dès l'annonce.
    _context.openPatient(
      (await _reader.stay(admissionId)).patient.id,
      admissionId: admissionId,
    );
    _context.notify(ClinicalChange.data);
    return admissionId;
  }

  Future<List<ServiceField>> _followupFields(AdmissionRow admission) async =>
      serviceFollowupFields(
        await ServiceFieldStore(_db, _writer).overrides(
          admission.unitId,
          admission.establishmentId,
          ServiceFieldKind.followup,
        ),
      );

  Future<void> addClinicalFollowup(ClinicalFollowupInput input) async {
    await _writer.transaction(() => _writeClinicalFollowup(input));
    _context.notify(ClinicalChange.data);
  }

  Future<void> _writeClinicalFollowup(ClinicalFollowupInput input) async {
    final stay = await _reader.stay(input.admissionId);
    if (!(await _reader.careUnits()).any(
      (u) => u.id == stay.admission.unitId,
    )) {
      throw const PatientActionException(
        'Ce séjour est hors de votre périmètre.',
      );
    }
    if (stay.admission.dischargedAt != null ||
        stay.admission.deletedAt != null ||
        stay.patient.deletedAt != null) {
      throw const PatientActionException('Ce séjour est terminé.');
    }
    final values = input.values.entries.where((e) => e.value.trim().isNotEmpty);
    if (values.isEmpty && input.priorityId == null) {
      throw const PatientActionException('Renseignez au moins une rubrique.');
    }
    final level = input.priorityId == null
        ? null
        : (await _levels())
              .where((l) => l.$1.id == input.priorityId)
              .firstOrNull;
    if (input.priorityId != null && level == null) {
      throw const PatientActionException('Ce statut n’est plus disponible.');
    }
    final fields = await _followupFields(stay.admission);
    final active = {
      for (final f in fields)
        if (f.enabled) f.code: f.label,
    };
    final store = ClinicalFollowupStore(_db, _reader);
    final target = input.editEntryId == null
        ? null
        : (await store.read(
            input.admissionId,
            fields,
          )).where((e) => e.id == input.editEntryId).firstOrNull;
    if (input.editEntryId != null &&
        (target == null ||
            target.section == ClinicalSection.priority ||
            input.priorityId != null ||
            input.values.length != 1 ||
            input.values.keys.single.code != target.section.code)) {
      throw const PatientActionException(
        'Cette information n’est plus modifiable.',
      );
    }
    if (target == null &&
        values.any((entry) => !active.containsKey(entry.key.code))) {
      throw const PatientActionException(
        'Une rubrique n’est plus disponible dans ce service. Actualisez la fiche.',
      );
    }
    final sheetId = target?.sheetId ?? LocalWriter.newId();
    final now = _now().toUtc();
    if (level != null && level.$1.id != stay.admission.priorityLevelId) {
      await _writer.update('admissions', input.admissionId, {
        'priority_level_id': level.$1.id,
      });
      await _writer.insert('clinical_notes', {
        'patient_id': stay.patient.id,
        'admission_id': input.admissionId,
        'unit_id': stay.admission.unitId,
        'kind': ClinicalSection.priority.code,
        'content': ClinicalFollowupStore.encode(sheetId, level.$1.name),
        'written_at': now,
      });
    }
    for (final entry in values) {
      final code = entry.key.code;
      final custom = code.startsWith(ServiceField.customFollowupPrefix);
      await _writer.insert('clinical_notes', {
        'patient_id': stay.patient.id,
        'admission_id': input.admissionId,
        'unit_id': stay.admission.unitId,
        'kind': custom ? ClinicalSection.monitoring.code : code,
        'content': ClinicalFollowupStore.encode(
          sheetId,
          entry.value.trim(),
          target: target?.id,
          customSection: custom
              ? ClinicalSection(code, target?.section.label ?? active[code]!)
              : null,
        ),
        'written_at': now,
      });
    }
  }

  static String _age(DateTime? birthDate, DateTime now) {
    if (birthDate == null) return '';
    final birthdayPassed =
        now.month > birthDate.month ||
        (now.month == birthDate.month && now.day >= birthDate.day);
    return '${now.year - birthDate.year - (birthdayPassed ? 0 : 1)}';
  }

  Future<void> updatePatient(PatientEditInput input) async {
    final stay = await _reader.stay(input.admissionId);
    if (!(await _reader.careUnits()).any(
      (u) => u.id == stay.admission.unitId,
    )) {
      throw const PatientActionException(
        'Ce séjour est hors de votre périmètre.',
      );
    }
    if (stay.admission.dischargedAt != null ||
        stay.admission.deletedAt != null ||
        stay.patient.deletedAt != null) {
      throw const PatientActionException('Ce séjour n’est plus modifiable.');
    }
    final now = _now().toUtc();
    final ageChanged =
        int.tryParse(_age(stay.patient.birthDate, now)) !=
        int.parse(input.age.trim());
    await _writer.transaction(() async {
      await _writer.update('patients', stay.patient.id, {
        'last_name': input.lastName.trim(),
        'first_name': input.firstName.trim(),
        'sex': input.sex < 0 ? null : _sexCodes[input.sex],
        'contact_phone': input.contactPhone,
        if (ageChanged) ...{
          'birth_date': DateTime.utc(now.year - int.parse(input.age.trim())),
          'birth_date_estimated': true,
        },
      });
      await _writer.update('admissions', input.admissionId, {
        'reason': input.reason.trim(),
      });
      if (input.history != null) {
        await _saveHistory(stay.patient.id, input.history!.trim());
      }
    });
    _context.notify(ClinicalChange.data);
  }

  /// Texte libre saisi à l'admission : une seule ligne, corrigée sur place.
  Future<MedicalHistoryRow?> _freeHistory(String patientId) =>
      (_db.select(_db.medicalHistory)
            ..where((h) => h.patientId.equals(patientId))
            ..where((h) => h.category.equals('medical'))
            ..where((h) => h.deletedAt.isNull())
            ..orderBy([(h) => OrderingTerm.asc(h.createdAt)])
            ..limit(1))
          .getSingleOrNull();

  Future<void> _saveHistory(String patientId, String text) async {
    final current = await _freeHistory(patientId);
    if (text == (current?.label ?? '')) return;
    if (current == null) {
      await _writer.insert('medical_history', {
        'patient_id': patientId,
        'category': 'medical',
        'label': text,
      });
    } else if (text.isEmpty) {
      await _writer.delete('medical_history', current.id);
    } else {
      await _writer.update('medical_history', current.id, {'label': text});
    }
  }

  Future<void> markSeen(String admissionId) async {
    final stay = await _reader.stay(admissionId);
    await _writer.insert('clinical_notes', {
      'patient_id': stay.patient.id,
      'admission_id': admissionId,
      'unit_id': stay.admission.unitId,
      'kind': 'seen',
      'content': 'Patient vu',
      'written_at': _now().toUtc(),
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> discharge(String admissionId, String kind) async {
    final status =
        await (_db.select(_db.admissionStatuses)
              ..where((s) => s.deletedAt.isNull() & s.label.equals(kind))
              ..limit(1))
            .getSingleOrNull();
    await _writer.update('admissions', admissionId, {
      'discharged_at': _now().toUtc(),
      'discharged_by': _current.value.accountId,
      'discharge_summary': kind,
      'status_id': status?.id,
    });
    // Le dossier reste ouvert, comme archive : l'oublier ferait afficher le
    // premier patient de la liste à sa place.
    _context.notify(ClinicalChange.data);
  }

  static (String, PriorityTone) _priority(PriorityLevelRow? level) =>
      level == null
      ? ('—', PriorityTone.standard)
      : (level.name, _tone(level.tone));

  static PriorityTone _tone(String code) => PriorityTone.values.firstWhere(
    (t) => t.name == code,
    orElse: () => PriorityTone.standard,
  );
}
