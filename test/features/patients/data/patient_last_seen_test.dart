import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';

import '../../../support/clinic_stack.dart';
import '../patients_test_stack.dart';

void main() {
  late ClinicStack s;
  final admissionAt = DateTime.utc(2026, 12, 10, 8);

  setUp(() async => s = await ClinicStack.create());
  tearDown(() async => s.dispose());

  for (final section in ClinicalSection.values) {
    test('le suivi ${section.code} relance le délai', () async {
      final id = await patientsSource(
        s,
        now: admissionAt,
      ).admit(fakeAdmission());
      final visitAt = admissionAt.add(const Duration(hours: 3));
      final source = patientsSource(s, now: visitAt);
      expect((await source.readData(id)).selected!.unseen, isTrue);
      final file = (await source.readData(id)).selected!;
      final input = section == ClinicalSection.priority
          ? ClinicalFollowupInput(
              id,
              {},
              priorityId: file.priorityLevels
                  .firstWhere((level) => level.id != file.priorityId)
                  .id,
            )
          : ClinicalFollowupInput(id, {section: 'Observation fictive'});
      await source.addClinicalFollowup(input);
      expect((await s.reader.stay(id)).lastSeenAt, visitAt);
      expect((await source.readData(id)).selected!.unseen, isFalse);
      final later = patientsSource(
        s,
        now: visitAt.add(const Duration(minutes: 25)),
      );
      expect(
        (await later.readData(id)).selected!.alarm,
        'Non vu depuis 25 min',
      );
    });
  }

  test(
    'le dernier suivi ou relevé prévaut, les suppressions sont ignorées',
    () async {
      final id = await patientsSource(
        s,
        now: admissionAt,
      ).admit(fakeAdmission());
      final followupAt = admissionAt.add(const Duration(hours: 3));
      final readingAt = followupAt.add(const Duration(minutes: 30));
      final source = patientsSource(s, now: followupAt);
      await source.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.subjective: 'Observation fictive',
        }),
      );
      final vitals = VitalsLocalDataSource(
        manager: s.t.manager,
        writer: s.t.writer,
        reader: s.reader,
        context: s.clinical,
        current: s.current,
        now: () => readingAt,
      );
      await vitals.record({'temp': (37, null)});
      expect((await s.reader.stay(id)).lastSeenAt, readingAt);
      final db = s.t.manager.db;
      final reading = await db.select(db.vitalReadings).getSingle();
      // Simule une suppression reçue par synchronisation.
      await (db.update(db.vitalReadings)..where((r) => r.id.equals(reading.id)))
          .write(VitalReadingsCompanion(deletedAt: Value(readingAt)));
      expect((await s.reader.stay(id)).lastSeenAt, followupAt);
      await patientsSource(s, now: readingAt).addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.monitoring: 'Contrôle fictif',
        }),
      );
      expect((await s.reader.stay(id)).lastSeenAt, readingAt);
    },
  );

  test('sans passage du séjour, le délai part de l’admission', () async {
    final id = await patientsSource(s, now: admissionAt).admit(fakeAdmission());
    final patient = (await s.reader.stay(id)).patient.id;
    for (final (kind, at, stayId) in [
      (
        'clinical_subjective',
        admissionAt.subtract(const Duration(days: 1)),
        id,
      ),
      (
        'clinical_monitoring',
        admissionAt.add(const Duration(hours: 1)),
        'autre-sejour',
      ),
      ('seen', admissionAt.add(const Duration(hours: 1)), id),
      ('transmission', admissionAt.add(const Duration(hours: 1)), id),
    ]) {
      await s.t.writer.insert('clinical_notes', {
        'patient_id': patient,
        'admission_id': stayId,
        'kind': kind,
        'content': 'Note fictive',
        'written_at': at,
      });
    }
    expect((await s.reader.stay(id)).lastSeenAt, isNull);
    final later = patientsSource(
      s,
      now: admissionAt.add(const Duration(hours: 3)),
    );
    expect((await later.readData(id)).selected!.alarm, 'Non vu depuis 3 h');
  });
}
