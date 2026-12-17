import 'package:lopitalo/features/ward/domain/entities/location_order.dart';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/organization/bed_labels.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';

/// Action refusée par l'état du service.
class WardActionException implements Exception {
  const WardActionException(this.message);

  final String message;
}

/// Base locale de la feature « Plan des lits ».
class WardLocalDataSource {
  WardLocalDataSource({
    required DatabaseManager manager,
    required LocalWriter writer,
    required ClinicalReader reader,
    required ClinicalContext context,
    DateTime Function()? now,
  }) : _manager = manager,
       _writer = writer,
       _reader = reader,
       _context = context,
       _now = now ?? DateTime.now;

  final DatabaseManager _manager;
  final LocalWriter _writer;
  final ClinicalReader _reader;
  final ClinicalContext _context;
  final DateTime Function() _now;

  AppDatabase get _db => _manager.db;

  static const _reasons = ['Rapprocher du poste', 'Isolement', 'Autre'];

  Future<List<RoomRow>> _rooms(String unitId) async {
    final rows =
        await (_db.select(_db.rooms)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.archivedAt.isNull() &
                    r.unitId.equals(unitId),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.sortOrder)]))
            .get();
    rows.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : compareLocationLabels(a.name, b.name);
    });
    return rows;
  }

  Future<List<BedRow>> _beds(String roomId) async {
    final rows =
        await (_db.select(_db.beds)
              ..where(
                (b) =>
                    b.deletedAt.isNull() &
                    b.archivedAt.isNull() &
                    b.roomId.equals(roomId),
              )
              ..orderBy([(b) => OrderingTerm.asc(b.sortOrder)]))
            .get();
    rows.sort((a, b) => compareLocationLabels(a.label, b.label));
    return rows;
  }

  Future<WardPlan> readPlan() async {
    final now = _now();
    final unit = await _reader.activeUnit();
    final stays = unit == null
        ? const <OpenStay>[]
        : await _reader.openStays(unit.id);
    final byBed = {
      for (final s in stays)
        if (s.bed != null) s.bed!.id: s,
    };
    final rooms = unit == null ? const <RoomRow>[] : await _rooms(unit.id);
    final wardRooms = <WardRoom>[];
    final details = <String, BedDetail>{};
    for (final room in rooms) {
      final beds = await _beds(room.id);
      final wardBeds = <WardBed>[];
      for (final b in beds) {
        final stay = byBed[b.id];
        if (stay != null) {
          details[b.id] = await _detail(stay, now);
          wardBeds.add(_occupied(b, room, stay, now));
        } else if (b.status != 'in_service') {
          wardBeds.add(
            WardBed(
              bedId: b.id,
              bed: b.label,
              room: room.name,
              state: BedState.unavailable,
              note: 'Indisponible',
            ),
          );
        } else {
          wardBeds.add(WardBed.free(b.label, room.name, bedId: b.id));
        }
      }
      final used = wardBeds.where((x) => x.state == BedState.occupied).length;
      wardRooms.add(
        WardRoom(
          id: room.id,
          prefix: room.prefix ?? '',
          name: room.name,
          occupancy: '$used sur ${wardBeds.length}',
          beds: wardBeds,
          summary: wardBeds.isEmpty
              ? 'Aucun lit'
              : '${wardBeds.length} lit${wardBeds.length > 1 ? 's' : ''} · '
                    '${wardBeds.first.bed} à ${wardBeds.last.bed}',
        ),
      );
    }
    final all = [for (final r in wardRooms) ...r.beds];
    final free = all.where((b) => b.state == BedState.free).toList();
    final open = stays
        .where((s) => s.admission.id == _context.admissionId)
        .firstOrNull;
    final selected = open?.bed == null
        ? (details.isEmpty ? null : details.values.first)
        : details[open!.bed!.id];
    int count(PriorityTone tone) =>
        all.where((b) => b.state == BedState.occupied && b.tone == tone).length;
    final chosenFree = free.where((b) => b.bedId == _context.bedId).firstOrNull;
    final prefix = _nextLetter(rooms);
    return WardPlan(
      services: await _services(),
      serviceId: unit?.id ?? '',
      service: unit?.name ?? '',
      patientCount: stays.length,
      freeCount: free.length,
      filters: [
        (WardBedFilter.all, 'Tous', all.length),
        (WardBedFilter.priority, 'Prioritaires', count(PriorityTone.urgent)),
        (WardBedFilter.watch, 'À surveiller', count(PriorityTone.watch)),
        (WardBedFilter.free, 'Libres', free.length),
      ],
      rooms: wardRooms,
      selected: selected,
      details: details,
      transferPatient: open?.name ?? '',
      transferFrom: open?.bedLabel ?? '',
      transferBeds: free,
      transferTo: (chosenFree ?? free.firstOrNull)?.bed ?? '',
      transferToId: (chosenFree ?? free.firstOrNull)?.bedId ?? '',
      transferReasons: _reasons,
      newRoom: WardRoom(
        prefix: prefix,
        name: 'Salle $prefix',
        occupancy: '',
        beds: [
          for (final label in BedLabels.series(prefix, 4))
            WardBed.free(label, 'Salle $prefix'),
        ],
      ),
    );
  }

  Future<List<WardService>> _services() async {
    final units = await _reader.careUnits();
    final rooms =
        await (_db.select(_db.rooms)..where(
              (r) =>
                  r.unitId.isIn(units.map((u) => u.id)) &
                  r.deletedAt.isNull() &
                  r.archivedAt.isNull(),
            ))
            .get();
    final beds =
        await (_db.select(_db.beds)..where(
              (b) =>
                  b.roomId.isIn(rooms.map((r) => r.id)) &
                  b.deletedAt.isNull() &
                  b.archivedAt.isNull() &
                  b.status.equals('in_service'),
            ))
            .get();
    final admissions =
        await (_db.select(_db.admissions)..where(
              (a) =>
                  a.unitId.isIn(units.map((u) => u.id)) &
                  a.deletedAt.isNull() &
                  a.dischargedAt.isNull(),
            ))
            .get();
    final assignments =
        await (_db.select(_db.bedAssignments)
              ..where(
                (b) =>
                    b.admissionId.isIn(admissions.map((a) => a.id)) &
                    b.deletedAt.isNull() &
                    b.endedAt.isNull(),
              )
              ..orderBy([(b) => OrderingTerm.desc(b.startedAt)]))
            .get();
    final assigned = <String>{};
    final occupied = <String>{};
    for (final assignment in assignments) {
      if (assigned.add(assignment.admissionId)) occupied.add(assignment.bedId);
    }
    final unitByRoom = {for (final r in rooms) r.id: r.unitId};
    final free = <String, int>{};
    for (final bed in beds) {
      if (!occupied.contains(bed.id)) {
        final unit = unitByRoom[bed.roomId]!;
        free.update(unit, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return [for (final u in units) WardService(u.id, u.name, free[u.id] ?? 0)];
  }

  Future<void> selectService(String unitId) async {
    final units = await _reader.careUnits();
    if (!units.any((u) => u.id == unitId)) {
      throw const WardActionException(
        'Ce service est indisponible ou non autorisé.',
      );
    }
    if ((await _reader.activeUnit())?.id == unitId) return;
    _context.bedId = null;
    _context.unitId = unitId;
  }

  WardBed _occupied(BedRow b, RoomRow room, OpenStay s, DateTime now) {
    final delay = s.unseenDelayMin;
    final seenFor = now.difference(s.lastSeenAt ?? s.admission.admittedAt);
    return WardBed(
      bedId: b.id,
      admissionId: s.admission.id,
      bed: b.label,
      room: room.name,
      patient: s.name,
      priority: s.priority?.name ?? '—',
      tone: _tone(s.priority?.tone),
      diagnosis: s.diagnosis,
      day: ClinicalFormat.stayDay(s.admission.admittedAt, now),
      late: delay != null && seenFor.inMinutes >= delay
          ? ClinicalFormat.duration(seenFor)
          : null,
    );
  }

  Future<BedDetail> _detail(OpenStay s, DateTime now) async {
    final a = s.admission;
    final p = s.patient;
    final latest = await _reader.latestReading(p.id);
    final temp = latest == null
        ? null
        : latest.$2
              .where((v) => ServiceField.fieldCode(v.parameter.code) == 'temp')
              .firstOrNull;
    final shown = temp ?? latest?.$2.firstOrNull;
    final delay = s.unseenDelayMin;
    final seenFor = now.difference(s.lastSeenAt ?? a.admittedAt);
    final doctor = await _reader.shortName(a.responsibleAccountId);
    final identity = [
      if (p.birthDate != null) ClinicalFormat.age(p.birthDate!, now),
      if (ClinicalFormat.sex(p.sex).isNotEmpty) ClinicalFormat.sex(p.sex),
      if (s.diagnosis.isNotEmpty) s.diagnosis,
    ].join(' · ');
    final day = ClinicalFormat.stayDay(a.admittedAt, now);
    return BedDetail(
      admissionId: a.id,
      bed: s.bedLabel,
      patient: s.name,
      priority: s.priority?.name ?? '—',
      tone: _tone(s.priority?.tone),
      identity: identity,
      stay: [if (s.diagnosis.isNotEmpty) s.diagnosis, day].join(' · '),
      alarm: 'Non vu depuis ${ClinicalFormat.duration(seenFor)}',
      alarmDetail: delay == null
          ? "Pas d'alarme pour ce niveau"
          : 'Alarme à ${ClinicalFormat.duration(Duration(minutes: delay))} '
                'pour ce niveau',
      alarmDetailShort: delay == null
          ? "Pas d'alarme"
          : 'Alarme à ${ClinicalFormat.duration(Duration(minutes: delay))}',
      facts: [
        ('Admission', '${ClinicalFormat.dayMonth(a.admittedAt)} · $day', true),
        if (a.plannedDischargeAt != null)
          (
            'Sortie prévue',
            ClinicalFormat.dayMonth(a.plannedDischargeAt!),
            true,
          ),
        if (doctor.isNotEmpty) ('Médecin', doctor, false),
      ],
      lastReading: shown?.text ?? 'Aucun relevé',
      lastReadingTime: latest == null
          ? ''
          : 'à ${ClinicalFormat.moment(latest.$1.takenAt, now)}',
    );
  }

  /// Lettre de la prochaine salle : celle qui suit les préfixes existants.
  static String _nextLetter(List<RoomRow> rooms) {
    final used = {
      for (final r in rooms)
        if ((r.prefix ?? '').isNotEmpty) r.prefix!.toUpperCase().codeUnitAt(0),
    };
    var code = 'A'.codeUnitAt(0);
    while (used.contains(code) && code < 'Z'.codeUnitAt(0)) {
      code++;
    }
    return String.fromCharCode(code);
  }

  Future<void> selectBed(WardBed bed) async {
    if (bed.admissionId != null) {
      final stay = await _reader.stay(bed.admissionId!);
      _context.openPatient(stay.patient.id, admissionId: bed.admissionId);
    } else {
      _context.bedId = bed.bedId;
      _context.notify(ClinicalChange.data);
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

  Future<void> changeBed(String bedId, String reason) async {
    final admissionId = _context.admissionId;
    if (admissionId == null) {
      throw const WardActionException("Ouvrez d'abord la fiche du patient.");
    }
    final stay = await _reader.stay(admissionId);
    if (stay.admission.dischargedAt != null) {
      throw const WardActionException("Ce patient n'est plus hospitalisé.");
    }
    final occupied = await _reader.openStays(stay.admission.unitId);
    if (occupied.any((s) => s.bed?.id == bedId)) {
      throw const WardActionException("Ce lit n'est plus libre.");
    }
    final to = await (_db.select(
      _db.beds,
    )..where((b) => b.id.equals(bedId))).getSingle();
    await _writer.insert('bed_assignments', {
      'admission_id': admissionId,
      'bed_id': bedId,
      'started_at': _now().toUtc(),
    });
    // La raison du changement reste dans les transmissions du séjour.
    await _writer.insert('clinical_notes', {
      'patient_id': stay.patient.id,
      'admission_id': admissionId,
      'unit_id': stay.admission.unitId,
      'kind': 'bed_change',
      'content': 'Changement de lit : ${stay.bedLabel} → ${to.label} · $reason',
      'written_at': _now().toUtc(),
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> setBedAvailable(String bedId, bool available) async {
    await _writer.update('beds', bedId, {
      'status': available ? 'in_service' : 'out_of_service',
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> addRoom(String name, List<String> beds) async {
    final unit = await _reader.activeUnit();
    if (unit == null) {
      throw const WardActionException('Aucun service de soins.');
    }
    final rooms = await _rooms(unit.id);
    await _writer.transaction(() async {
      final roomId = await _writer.insert('rooms', {
        'unit_id': unit.id,
        'name': name,
        'prefix': beds.first.replaceAll(RegExp(r'\d'), ''),
        'sort_order': rooms.length,
      });
      for (final (i, label) in beds.indexed) {
        await _writer.insert('beds', {
          'room_id': roomId,
          'label': label,
          'sort_order': i,
        });
      }
    });
    _context.notify(ClinicalChange.data);
  }

  Future<RoomRow> _editableRoom(String roomId) async {
    final unit = await _reader.activeUnit();
    final room = unit == null
        ? null
        : (await _rooms(unit.id)).where((r) => r.id == roomId).firstOrNull;
    if (room == null) {
      throw const WardActionException('Cette salle est indisponible.');
    }
    return room;
  }

  Future<void> _ensureEmpty(List<BedRow> beds, String unitId) async {
    final ids = beds.map((b) => b.id).toSet();
    final stays = await _reader.openStays(unitId);
    if (stays.any((s) => ids.contains(s.bed?.id))) {
      throw const WardActionException(
        'Déplacez les patients avant de supprimer un lit occupé ou sa salle.',
      );
    }
  }

  Future<void> updateRoom(
    String roomId,
    String name,
    String prefix,
    List<String> labels,
  ) async {
    await _writer.transaction(() async {
      final room = await _editableRoom(roomId);
      final beds = await _beds(roomId);
      final removed = beds.skip(labels.length).toList();
      await _ensureEmpty(removed, room.unitId);
      await _writer.update('rooms', roomId, {'name': name, 'prefix': prefix});
      for (final (i, label) in labels.indexed) {
        if (i < beds.length) {
          await _writer.update('beds', beds[i].id, {'label': label});
        } else {
          await _writer.insert('beds', {
            'room_id': roomId,
            'label': label,
            'sort_order': i,
          });
        }
      }
      for (final bed in removed) {
        await _writer.delete('beds', bed.id);
      }
      if (removed.any((b) => b.id == _context.bedId)) _context.bedId = null;
    });
    _context.notify(ClinicalChange.data);
  }

  Future<void> deleteRoom(String roomId) async {
    await _writer.transaction(() async {
      final room = await _editableRoom(roomId);
      final beds = await _beds(roomId);
      await _ensureEmpty(beds, room.unitId);
      for (final bed in beds) {
        await _writer.delete('beds', bed.id);
      }
      await _writer.delete('rooms', roomId);
      if (beds.any((b) => b.id == _context.bedId)) _context.bedId = null;
    });
    _context.notify(ClinicalChange.data);
  }

  static PriorityTone _tone(String? code) => PriorityTone.values.firstWhere(
    (t) => t.name == code,
    orElse: () => PriorityTone.standard,
  );
}
