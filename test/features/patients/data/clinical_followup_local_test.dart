import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import '../../../support/clinic_stack.dart';
import '../patients_test_stack.dart';

void main() {
  test(
    'conserve chaque rubrique, les anciennes valeurs et le séjour associé',
    () async {
      final s = await ClinicStack.create();
      addTearDown(s.dispose);
      final first = patientsSource(s, now: DateTime.utc(2026, 12, 10, 8));
      final id = await first.admit(fakeAdmission());
      await first.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.subjective: '  Plainte fictive initiale  ',
          ClinicalSection.diagnosis: 'Diagnostic fictif',
          ClinicalSection.treatment: 'Recommandation fictive',
        }),
      );
      final later = patientsSource(s, now: DateTime.utc(2026, 12, 11, 9));
      await later.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.subjective: 'Évolution fictive',
          ClinicalSection.diagnosis: '  ',
          ClinicalSection.monitoring: 'Surveillance fictive',
        }),
      );
      final file = (await later.readData(id)).selected!;
      expect(file.clinicalHistory, hasLength(5));
      expect(file.clinicalSummary, hasLength(4));
      final values = {
        for (final e in file.clinicalSummary) e.section: e.content,
      };
      expect(values[ClinicalSection.subjective], 'Évolution fictive');
      expect(values[ClinicalSection.diagnosis], 'Diagnostic fictif');
      expect(file.clinicalHistory.last.content, isNot(startsWith('  ')));
      expect(file.clinicalHistory.every((e) => e.meta.isNotEmpty), isTrue);
      expect(file.note, 'Aucune transmission pour ce séjour.');
      final db = s.t.manager.db;
      final ops = await db.select(db.ops).get();
      expect(ops.where((o) => o.targetTable == 'clinical_notes'), hasLength(5));

      // Un autre séjour du même patient ne reprend pas les observations.
      final other = await later.admit(fakeAdmission());
      await s.t.writer.update('admissions', other, {
        'patient_id': file.patientId,
      });
      final otherFile = (await later.readData(other)).selected!;
      expect(otherFile.clinicalHistory, isEmpty);
      expect(otherFile.clinicalSummary, isEmpty);
      expect(
        (await later.readData(id)).selected!.clinicalHistory,
        hasLength(5),
      );
    },
  );
}
