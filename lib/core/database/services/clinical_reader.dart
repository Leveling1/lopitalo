import 'package:drift/drift.dart';
import 'vital_reading_versions.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';

import '../../access/current_account.dart';
import '../../clinical/clinical_context.dart';
import '../../clinical/clinical_format.dart';
import '../../clinical/vital_flags.dart';
import '../app_database.dart';
import '../database_manager.dart';

/// Séjour en cours, avec ce qu'en montrent les listes.
class OpenStay {
  const OpenStay({
    required this.admission,
    required this.patient,
    required this.bed,
    required this.room,
    required this.priority,
    required this.diagnosis,
    required this.lastSeenAt,
  });

  final AdmissionRow admission;
  final PatientRow patient;
  final BedRow? bed;
  final RoomRow? room;
  final PriorityLevelRow? priority;

  /// Diagnostic principal, sinon le motif d'admission.
  final String diagnosis;

  /// Dernier relevé ou suivi clinique depuis l’admission.
  final DateTime? lastSeenAt;

  String get name => '${patient.lastName} ${patient.firstName}'.trim();
  String get bedLabel => bed?.label ?? '—';

  /// Délai d'alarme « non vu » : celui du séjour, sinon de la priorité.
  int? get unseenDelayMin =>
      admission.unseenDelayMin ?? priority?.defaultUnseenDelayMin;
}

/// Une valeur d'un relevé, prête à afficher.
class ShownVital {
  const ShownVital(this.parameter, this.value, this.text, this.flag);

  final VitalParameterRow parameter;
  final VitalValueRow value;

  /// `38,6 °C`, `135/85`.
  final String text;
  final VitalFlag? flag;
}

/// Lectures partagées par les features cliniques (patients, lits, alertes,
/// accueil). Lecture seule ; chaque feature écrit par le [LocalWriter].
class ClinicalReader {
  ClinicalReader(this._manager, this._context, this._current);

  final DatabaseManager _manager;
  final ClinicalContext _context;
  final CurrentAccountHolder _current;

  AppDatabase get _db => _manager.db;

  /// Services de soins que le compte peut voir, dans l'ordre.
  Future<List<UnitRow>> careUnits() async {
    final units =
        await (_db.select(_db.units)
              ..where(
                (u) =>
                    u.deletedAt.isNull() &
                    u.archivedAt.isNull() &
                    u.kind.equals('care'),
              )
              ..orderBy([(u) => OrderingTerm.asc(u.sortOrder)]))
            .get();
    final account = _current.valueOrNull;
    if (account == null || account.wholeEstablishment) return units;
    return [
      for (final u in units)
        if (account.unitIds.contains(u.id)) u,
    ];
  }

  /// Service affiché (choisi, sinon le premier service de soins du compte).
  Future<UnitRow?> activeUnit() async {
    final units = await careUnits();
    if (units.isEmpty) return null;
    return units.firstWhere(
      (u) => u.id == _context.unitId,
      orElse: () => units.first,
    );
  }

  /// Séjours en cours d'un service, triés par lit.
  Future<List<OpenStay>> openStays(String unitId) async {
    final admissions =
        await (_db.select(_db.admissions)..where(
              (a) =>
                  a.deletedAt.isNull() &
                  a.dischargedAt.isNull() &
                  a.unitId.equals(unitId),
            ))
            .get();
    final stays = [for (final a in admissions) await _stay(a)];
    stays.sort((a, b) {
      final byRoom = (a.room?.sortOrder ?? 999).compareTo(
        b.room?.sortOrder ?? 999,
      );
      if (byRoom != 0) return byRoom;
      return (a.bed?.sortOrder ?? 999).compareTo(b.bed?.sortOrder ?? 999);
    });
    return stays;
  }

  /// Séjour en cours d'un patient, s'il est hospitalisé.
  Future<OpenStay?> openStayOf(String patientId) async {
    final admission =
        await (_db.select(_db.admissions)
              ..where(
                (a) =>
                    a.deletedAt.isNull() &
                    a.dischargedAt.isNull() &
                    a.patientId.equals(patientId),
              )
              ..limit(1))
            .getSingleOrNull();
    return admission == null ? null : _stay(admission);
  }

  Future<OpenStay> stay(String admissionId) async => _stay(
    await (_db.select(
      _db.admissions,
    )..where((a) => a.id.equals(admissionId))).getSingle(),
  );

  Future<OpenStay> _stay(AdmissionRow a) async {
    final patient = await (_db.select(
      _db.patients,
    )..where((p) => p.id.equals(a.patientId))).getSingle();
    final bed = await currentBed(a.id);
    final room = bed == null
        ? null
        : await (_db.select(
            _db.rooms,
          )..where((r) => r.id.equals(bed.roomId))).getSingleOrNull();
    final priority = a.priorityLevelId == null
        ? null
        : await (_db.select(
            _db.priorityLevels,
          )..where((p) => p.id.equals(a.priorityLevelId!))).getSingleOrNull();
    final diagnosis =
        await (_db.select(_db.diagnoses)
              ..where(
                (d) =>
                    d.deletedAt.isNull() &
                    d.patientId.equals(a.patientId) &
                    d.status.equals('active'),
              )
              ..orderBy([
                (d) => OrderingTerm.desc(d.isPrimary),
                (d) => OrderingTerm.desc(d.diagnosedAt),
              ])
              ..limit(1))
            .getSingleOrNull();
    return OpenStay(
      admission: a,
      patient: patient,
      bed: bed,
      room: room,
      priority: priority,
      diagnosis: diagnosis?.label ?? a.reason ?? '',
      lastSeenAt: await lastSeen(
        a.patientId,
        since: a.admittedAt,
        admissionId: a.id,
      ),
    );
  }

  /// Lit occupé en ce moment par un séjour.
  Future<BedRow?> currentBed(String admissionId) async {
    final assignment =
        await (_db.select(_db.bedAssignments)
              ..where(
                (b) =>
                    b.deletedAt.isNull() &
                    b.admissionId.equals(admissionId) &
                    b.endedAt.isNull(),
              )
              ..orderBy([(b) => OrderingTerm.desc(b.startedAt)])
              ..limit(1))
            .getSingleOrNull();
    if (assignment == null) return null;
    return (_db.select(
      _db.beds,
    )..where((b) => b.id.equals(assignment.bedId))).getSingleOrNull();
  }

  /// Dernier relevé ou suivi clinique, sans les anciens marquages « vu ».
  Future<DateTime?> lastSeen(
    String patientId, {
    DateTime? since,
    String? admissionId,
  }) async {
    final reading =
        await (_db.select(_db.vitalReadings)
              ..where(
                (r) => r.deletedAt.isNull() & r.patientId.equals(patientId),
              )
              ..where(
                (r) => since == null
                    ? const Constant(true)
                    : r.takenAt.isBiggerOrEqualValue(since),
              )
              ..where(
                (r) => admissionId == null
                    ? const Constant(true)
                    : r.admissionId.equals(admissionId),
              )
              ..orderBy([(r) => OrderingTerm.desc(r.takenAt)])
              ..limit(1))
            .getSingleOrNull();
    final note =
        await (_db.select(_db.clinicalNotes)
              ..where(
                (n) =>
                    n.deletedAt.isNull() &
                    n.patientId.equals(patientId) &
                    n.kind.isIn(ClinicalSection.values.map((s) => s.code)),
              )
              ..where(
                (n) => since == null
                    ? const Constant(true)
                    : n.writtenAt.isBiggerOrEqualValue(since),
              )
              ..where(
                (n) => admissionId == null
                    ? const Constant(true)
                    : n.admissionId.equals(admissionId),
              )
              ..orderBy([(n) => OrderingTerm.desc(n.writtenAt)])
              ..limit(1))
            .getSingleOrNull();
    final times = [?reading?.takenAt, ?note?.writtenAt];
    if (times.isEmpty) return null;
    times.sort();
    return times.last;
  }

  /// Dernier relevé du patient et ses valeurs, dans l'ordre des paramètres.
  Future<(VitalReadingRow, List<ShownVital>)?> latestReading(
    String patientId,
  ) async {
    final reading = await VitalReadingVersions(_db).latest(patientId);
    if (reading == null) return null;
    return (reading, await readingValues(reading.id));
  }

  Future<List<ShownVital>> readingValues(String readingId) async {
    var original =
        await (_db.select(_db.vitalReadings)
              ..where((r) => r.id.equals(readingId) & r.deletedAt.isNull()))
            .getSingleOrNull();
    if (original == null) return [];
    final target = VitalReadingVersions.target(original);
    if (target != null) {
      final correction = original;
      original =
          await (_db.select(_db.vitalReadings)
                ..where((r) => r.id.equals(target) & r.deletedAt.isNull()))
              .getSingleOrNull();
      if (original == null ||
          original.patientId != correction.patientId ||
          original.admissionId != correction.admissionId ||
          original.visitId != correction.visitId ||
          original.takenAt != correction.takenAt ||
          VitalReadingVersions.target(original) != null) {
        return [];
      }
    }
    final effective = await VitalReadingVersions(_db).resolve(original);
    final values =
        await (_db.select(_db.vitalValues)..where(
              (v) => v.readingId.equals(effective.id) & v.deletedAt.isNull(),
            ))
            .get();
    final parameters = {
      for (final p in await _db.select(_db.vitalParameters).get()) p.id: p,
    };
    final shown = [
      for (final v in values)
        if (parameters[v.parameterId] case final p?)
          ShownVital(p, v, format(p, v), VitalFlag.fromCode(v.flag)),
    ];
    shown.sort(
      (a, b) => a.parameter.sortOrder.compareTo(b.parameter.sortOrder),
    );
    return shown;
  }

  /// Valeur du paramètre [code] dans un relevé (`temp`, `spo2`…).
  static ShownVital? valueOf(List<ShownVital> values, String code) =>
      values.where((v) => v.parameter.code == code).firstOrNull;

  /// `38,6 °C`, `135/85`, `3 /10`.
  static String format(VitalParameterRow p, VitalValueRow v) {
    if (v.valueNum == null) return v.valueText ?? '';
    final first = ClinicalFormat.number(v.valueNum!, p.decimals);
    if (p.valueType == 'pair') {
      final second = v.valueNum2 == null
          ? ''
          : '/${ClinicalFormat.number(v.valueNum2!, p.decimals)}';
      return '$first$second';
    }
    final unit = p.unit;
    if (unit == null || unit.isEmpty) return first;
    return '$first $unit';
  }

  /// Normes d'un paramètre pour ce patient (âge, sexe), sinon les normes
  /// générales du paramètre.
  Future<VitalRange> rangeFor(
    VitalParameterRow parameter,
    PatientRow patient,
    DateTime now,
  ) async {
    final ranges =
        await (_db.select(_db.vitalNormalRanges)..where(
              (r) => r.deletedAt.isNull() & r.parameterId.equals(parameter.id),
            ))
            .get();
    final ageDays = patient.birthDate == null
        ? null
        : now.difference(patient.birthDate!).inDays;
    VitalNormalRangeRow? best;
    for (final r in ranges) {
      if (r.sex != null && r.sex != patient.sex) continue;
      if (ageDays != null) {
        if (r.ageMinDays != null && ageDays < r.ageMinDays!) continue;
        if (r.ageMaxDays != null && ageDays > r.ageMaxDays!) continue;
      } else if (r.ageMinDays != null || r.ageMaxDays != null) {
        continue;
      }
      best = r;
    }
    return VitalRange(
      normalLow: best?.normalLow,
      normalHigh: best?.normalHigh,
      criticalLow: best?.criticalLow,
      criticalHigh: best?.criticalHigh,
    );
  }

  /// `Mbuyi G.` (vide si inconnu).
  Future<String> shortName(String? accountId) async {
    if (accountId == null) return '';
    final a = await (_db.select(
      _db.accounts,
    )..where((x) => x.id.equals(accountId))).getSingleOrNull();
    return a == null ? '' : ClinicalFormat.shortName(a.lastName, a.firstName);
  }

  /// `Mbuyi Grâce` (vide si inconnu).
  Future<String> fullName(String? accountId) async {
    if (accountId == null) return '';
    final a = await (_db.select(
      _db.accounts,
    )..where((x) => x.id.equals(accountId))).getSingleOrNull();
    return a == null ? '' : '${a.lastName} ${a.firstName}';
  }
}
