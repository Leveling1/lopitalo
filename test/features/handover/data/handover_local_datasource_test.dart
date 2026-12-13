import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_local_datasource.dart';

import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';
import '../handover_test_stack.dart';

void main() {
  late ClinicStack s;
  late HandoverLocalDataSource handover;
  var now = DateTime(2027, 1, 14, 14, 10);

  setUp(() async {
    s = await ClinicStack.create();
    now = DateTime(2027, 1, 14, 14, 10);
    handover = handoverSource(s, now: () => now);
  });
  tearDown(() async => s.dispose());

  test('garde de jour, rien à faire', () async {
    final data = await handover.readData();
    expect(data.shift, 'Garde de jour');
    expect(data.shiftDate, '14/01');
    expect(data.relayShift, 'Jour → nuit · 18:00');
    expect(data.todo, isEmpty);
    expect(data.patient, isEmpty);
    expect(data.taskTimes, ['Dans 1 h', '16:00', 'Fin de garde']);
  });

  test('garde de nuit après 18 h, et avant 6 h', () async {
    now = DateTime(2027, 1, 14, 22);
    expect((await handover.readData()).shift, 'Garde de nuit');
    now = DateTime(2027, 1, 15, 3);
    final data = await handover.readData();
    expect(data.shiftDate, '14/01');
    expect(data.relayShift, 'Nuit → jour · 06:00');
  });

  test('note et tâche : fil du patient, à faire, puis faite', () async {
    await patientsSource(s).admit(fakeAdmission());
    await handover.addNote('Nuit calme.');
    var data = await handover.readData();
    await handover.addTask(
      'Contrôler la température',
      data.taskDueTimes[1],
      false,
    );
    data = await handover.readData();
    expect(data.notes.map((n) => n.text), [
      'Contrôler la température',
      'Nuit calme.',
    ]);
    expect(data.notes.first.task, '16:00');
    expect(data.todo.single.title, 'Contrôler la température');
    expect(data.todo.single.detail, 'A1 · Testeur Paul');
    expect(data.todo.single.late, isFalse);

    now = DateTime(2027, 1, 14, 16, 30);
    data = await handover.readData();
    expect(data.todo.single.late, isTrue);

    await handover.setTaskDone(data.todo.single.id, true);
    data = await handover.readData();
    expect(data.todo, isEmpty);
    expect(data.doneCount, 1);
    expect(data.recentDone.single.time, '16:30');
  });

  test('relève : patient noté pendant la garde, priorités d’abord', () async {
    final patients = patientsSource(s);
    await patients.admit(fakeAdmission(firstName: 'Jean', level: 2));
    await handover.addNote('Douleurs, surveiller la diurèse.');
    await patients.admit(fakeAdmission(level: 0));
    final data = await handover.readData();
    expect(data.relayTotal, 2);
    expect(data.relay.first.tone, PriorityTone.urgent);
    expect(
      data.relay.map((e) => e.text),
      contains('Douleurs, surveiller la diurèse.'),
    );
  });

  test('tâche répétée : la suivante est créée une fois faite', () async {
    await patientsSource(s).admit(fakeAdmission());
    final due = DateTime(2027, 1, 14, 12);
    await s.t.writer.insert('reminders', {
      'patient_id': s.clinical.patientId,
      'admission_id': s.clinical.admissionId,
      'title': 'Glycémie',
      'due_at': due.toUtc(),
      'repeat_min': 240,
      'recipient_kind': 'unit_team',
    });
    var data = await handover.readData();
    await handover.setTaskDone(data.todo.single.id, true);
    data = await handover.readData();
    expect(data.todo.single.time, '16:00');
  });

  test('sans dossier ouvert : note refusée', () async {
    await expectLater(
      handover.addNote('Texte'),
      throwsA(isA<HandoverActionException>()),
    );
  });
}
