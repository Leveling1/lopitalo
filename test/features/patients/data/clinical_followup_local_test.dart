import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import '../../../support/clinic_stack.dart';
import '../patients_test_stack.dart';

void main() {
  test(
    'regroupe les fiches et corrige une ancienne rubrique sans changer le résumé récent',
    () async {
      final s = await ClinicStack.create();
      addTearDown(s.dispose);
      final first = patientsSource(s, now: DateTime.utc(2026, 12, 10, 8));
      final id = await first.admit(fakeAdmission());
      await first.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Traitement fictif A',
          ClinicalSection.diagnosis: 'Diagnostic fictif A',
        }),
      );
      var file = (await first.readData(id)).selected!;
      expect(file.clinicalSheets, hasLength(1));
      expect(file.clinicalSheets.single.entries, hasLength(2));
      expect(
        file.clinicalSheets.single.entries.every((e) => e.before == null),
        isTrue,
      );
      final original = file.clinicalHistory.firstWhere(
        (e) => e.section == ClinicalSection.treatment,
      );
      final later = patientsSource(s, now: DateTime.utc(2026, 12, 11, 9));
      await later.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Traitement fictif B',
        }),
      );
      file = (await later.readData(id)).selected!;
      expect(file.clinicalSheets, hasLength(2));
      expect(
        file.clinicalSheets.first.entries.single.before,
        'Traitement fictif A',
      );
      final correction = patientsSource(s, now: DateTime.utc(2026, 12, 12, 9));
      await correction.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Traitement fictif A corrigé',
        }, editEntryId: original.id),
      );
      file = (await correction.readData(id)).selected!;
      expect(file.clinicalSheets, hasLength(2));
      expect(file.clinicalHistory, hasLength(3));
      expect(
        file.clinicalSheets.first.entries.single.before,
        'Traitement fictif A corrigé',
      );
      expect(
        file.clinicalSheets.last.entries
            .firstWhere((e) => e.id == original.id)
            .meta,
        startsWith('Modifié le'),
      );
      expect(
        file.clinicalSummary
            .firstWhere((e) => e.section == ClinicalSection.treatment)
            .content,
        'Traitement fictif B',
      );
      final current = file.clinicalSheets.first.entries.single;
      await correction.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Traitement fictif C',
        }, editEntryId: current.id),
      );
      file = (await correction.readData(id)).selected!;
      expect(
        file.clinicalSummary
            .firstWhere((e) => e.section == ClinicalSection.treatment)
            .content,
        'Traitement fictif C',
      );
      // La réouverture retrouve les mêmes valeurs ; seules des insertions sont partagées.
      expect(
        (await patientsSource(s).readData(id)).selected!.clinicalSheets,
        file.clinicalSheets,
      );
      final db = s.t.manager.db;
      final notes = await db.select(db.clinicalNotes).get();
      expect(notes, hasLength(5));
      final ops = await db.select(db.ops).get();
      expect(
        ops
            .where((o) => o.targetTable == 'clinical_notes')
            .every((o) => o.action == 'insert'),
        isTrue,
      );
    },
  );

  test('reprend les anciennes notes dans une fiche modifiable', () async {
    final s = await ClinicStack.create();
    addTearDown(s.dispose);
    final source = patientsSource(s);
    final id = await source.admit(fakeAdmission());
    final file = (await source.readData(id)).selected!;
    final now = DateTime.utc(2026, 12, 10, 8);
    for (final section in [
      ClinicalSection.subjective,
      ClinicalSection.diagnosis,
    ]) {
      await s.t.writer.insert('clinical_notes', {
        'patient_id': file.patientId,
        'admission_id': id,
        'unit_id': s.clinical.unitId,
        'kind': section.code,
        'content': 'Ancienne observation fictive',
        'written_at': now,
      });
    }
    var updated = (await source.readData(id)).selected!;
    expect(updated.clinicalSheets, hasLength(1));
    expect(updated.clinicalSheets.single.entries, hasLength(2));
    final entry = updated.clinicalHistory.first;
    await source.addClinicalFollowup(
      ClinicalFollowupInput(id, {
        entry.section: 'Ancienne observation corrigée',
      }, editEntryId: entry.id),
    );
    updated = (await source.readData(id)).selected!;
    expect(updated.clinicalHistory, hasLength(2));
    expect(
      updated.clinicalHistory.first.content,
      'Ancienne observation corrigée',
    );
  });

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
