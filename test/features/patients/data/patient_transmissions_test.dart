import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import '../../../support/clinic_stack.dart';
import '../patients_test_stack.dart';
import '../../handover/handover_test_stack.dart';

void main() {
  late ClinicStack s;
  setUp(() async => s = await ClinicStack.create());
  tearDown(() async => s.dispose());

  test(
    'priorité puis alphabet dans les deux listes, sans doubler les tâches',
    () async {
      final source = patientsSource(s);
      final zulu = await source.admit(
        fakeAdmission(lastName: 'Zulu fictif', level: 0),
      );
      await handoverSource(s).addNote('Note fictive Zulu');
      final alpha = await source.admit(
        fakeAdmission(lastName: 'Alpha fictif', level: 0),
      );
      final due = DateTime(2027, 2, 15, 16, 45);
      await handoverSource(s).addTask('Tâche fictive Alpha', due, false);
      await handoverSource(s).addNote('Note fictive Alpha');
      var data = await source.readData();
      expect(data.patients.map((p) => p.admissionId), [alpha, zulu]);
      expect(data.transmissions.map((e) => e.patient.admissionId), [
        alpha,
        alpha,
        zulu,
      ]);
      expect(data.transmissions.where((e) => e.isTask), hasLength(1));
      expect(data.transmissions.first.meta, contains('15/02'));
      final levels = await s.t.manager.db
          .select(s.t.manager.db.priorityLevels)
          .get();
      await s.t.writer.update('admissions', zulu, {
        'priority_level_id': levels.firstWhere((l) => l.tone == 'urgent').id,
      });
      data = await source.readData();
      expect(data.patients.first.admissionId, zulu);
      expect(data.transmissions.first.patient.admissionId, zulu);
      final outside = await source.readData(
        null,
        PatientScope(unitId: 'inaccessible'),
      );
      expect(outside.transmissions, isEmpty);
    },
  );

  test(
    'exclut les anciens séjours, les suppressions et les tâches privées des autres',
    () async {
      final source = patientsSource(s);
      final old = await source.admit(fakeAdmission(lastName: 'Ancien fictif'));
      await handoverSource(s).addNote('Ancienne note fictive');
      final patientId = (await source.readData()).selected!.patientId;
      await source.discharge(old, 'Sorti');
      final active = await source.admit(
        fakeAdmission(lastName: 'Actif fictif'),
      );
      await handoverSource(s).addNote('Note active fictive');
      await source.markSeen(active);
      await s.t.writer.insert('reminders', {
        'patient_id': patientId,
        'admission_id': active,
        'title': 'Tâche privée fictive',
        'due_at': DateTime.now().toUtc(),
        'recipient_kind': 'account',
        'recipient_account_id': 'autre-compte-fictif',
      });
      final deleted = await s.t.writer.insert('clinical_notes', {
        'patient_id': patientId,
        'admission_id': active,
        'unit_id': s.clinical.unitId,
        'kind': 'handover',
        'content': 'Note supprimée fictive',
        'written_at': DateTime.now().toUtc(),
      });
      // Simule une suppression reçue par synchronisation.
      await s.t.manager.db.customStatement(
        'UPDATE clinical_notes SET deleted_at = ? WHERE id = ?',
        [DateTime.now().millisecondsSinceEpoch ~/ 1000, deleted],
      );
      final data = await source.readData();
      expect(data.transmissions.map((e) => e.text), ['Note active fictive']);
    },
  );
}
