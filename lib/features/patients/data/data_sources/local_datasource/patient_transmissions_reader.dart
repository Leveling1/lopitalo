import 'package:drift/drift.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/database/app_database.dart' hide PatientRow;
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

/// Lecture groupée, limitée aux séjours et aux destinataires autorisés.
Future<List<PatientTransmission>> readPatientTransmissions(
  AppDatabase db,
  List<PatientRow> patients,
  String accountId,
) async {
  if (patients.isEmpty) return const [];
  final ids = patients.map((p) => p.admissionId).toList();
  final notes =
      await (db.select(db.clinicalNotes)
            ..where(
              (n) =>
                  n.deletedAt.isNull() &
                  n.admissionId.isIn(ids) &
                  n.kind.isIn(['handover', 'bed_change']),
            )
            ..orderBy([(n) => OrderingTerm.desc(n.writtenAt)]))
          .get();
  final tasks =
      await (db.select(db.reminders)
            ..where(
              (r) =>
                  r.deletedAt.isNull() &
                  r.admissionId.isIn(ids) &
                  (r.recipientKind.equals('unit_team') |
                      r.recipientAccountId.equals(accountId)),
            )
            ..orderBy([(r) => OrderingTerm.asc(r.dueAt)]))
          .get();
  final byAdmission = <String, List<PatientTransmission>>{};
  final byId = {for (final p in patients) p.admissionId: p};
  for (final task in tasks) {
    (byAdmission[task.admissionId!] ??= []).add(
      PatientTransmission(
        patient: byId[task.admissionId]!,
        text: task.title,
        meta:
            '${task.doneAt == null ? 'À faire' : 'Faite'} · ${ClinicalFormat.dateTime(task.dueAt)}',
        isTask: true,
        done: task.doneAt != null,
      ),
    );
  }
  for (final note in notes) {
    (byAdmission[note.admissionId!] ??= []).add(
      PatientTransmission(
        patient: byId[note.admissionId]!,
        text: note.content,
        meta: 'Note · ${ClinicalFormat.dateTime(note.writtenAt)}',
        isTask: false,
      ),
    );
  }
  return [for (final p in patients) ...?byAdmission[p.admissionId]];
}
