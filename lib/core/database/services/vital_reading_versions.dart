import 'dart:convert';
import 'package:drift/drift.dart';
import '../app_database.dart';

/// Corrections ajoutées dans les tables existantes, sans écraser la mesure.
class VitalReadingVersions {
  const VitalReadingVersions(this.db);
  final AppDatabase db;

  static String encode(String target) =>
      jsonEncode({'vital_correction': 1, 'target': target});

  static String? target(VitalReadingRow row) {
    try {
      final value = jsonDecode(row.note ?? '');
      if (value is Map &&
          value['vital_correction'] == 1 &&
          value['target'] is String) {
        return value['target'] as String;
      }
    } on FormatException {
      // Une note libre n'est pas une correction.
    }
    return null;
  }

  Future<List<VitalReadingRow>> readings(String patientId) async => [
    for (final row
        in await (db.select(db.vitalReadings)
              ..where(
                (r) => r.patientId.equals(patientId) & r.deletedAt.isNull(),
              )
              ..orderBy([
                (r) => OrderingTerm.desc(r.takenAt),
                (r) => OrderingTerm.desc(r.id),
              ]))
            .get())
      if (target(row) == null) row,
  ];

  /// Charge par petits lots : les listes de lits ne lisent pas tout le séjour.
  Future<VitalReadingRow?> latest(String patientId) async {
    const batch = 16;
    for (var offset = 0; ; offset += batch) {
      final rows =
          await (db.select(db.vitalReadings)
                ..where(
                  (r) => r.patientId.equals(patientId) & r.deletedAt.isNull(),
                )
                ..orderBy([
                  (r) => OrderingTerm.desc(r.takenAt),
                  (r) => OrderingTerm.desc(r.id),
                ])
                ..limit(batch, offset: offset))
              .get();
      final original = rows.where((r) => target(r) == null).firstOrNull;
      if (original != null) return original;
      if (rows.length < batch) return null;
    }
  }

  Future<VitalReadingRow> resolve(VitalReadingRow original) async {
    final candidates =
        await (db.select(db.vitalReadings)
              ..where(
                (r) =>
                    r.patientId.equals(original.patientId) &
                    r.takenAt.equals(original.takenAt) &
                    r.deletedAt.isNull(),
              )
              ..orderBy([
                (r) => OrderingTerm.desc(r.updatedAt),
                (r) => OrderingTerm.desc(r.id),
              ]))
            .get();
    return candidates
            .where(
              (r) =>
                  target(r) == original.id &&
                  r.admissionId == original.admissionId &&
                  r.visitId == original.visitId &&
                  r.takenAt == original.takenAt,
            )
            .firstOrNull ??
        original;
  }
}
