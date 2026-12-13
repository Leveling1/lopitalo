import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_local_datasource.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

import '../../../support/clinic_stack.dart';
import '../../lab/lab_test_stack.dart';
import '../../patients/patients_test_stack.dart';
import '../home_test_stack.dart';

void main() {
  late ClinicStack s;
  late HomeLocalDataSource home;
  late DateTime now;

  setUp(() async {
    s = await ClinicStack.create();
    now = DateTime.now();
    home = homeSource(s, now: () => now);
  });
  tearDown(() async => s.dispose());

  String figure(List<HomeFigure> figures, String label) =>
      figures.firstWhere((f) => f.label == label).value;

  test('service vide', () async {
    final data = await home.readOverview();
    expect(data.alarm, isNull);
    expect(data.todos, isEmpty);
    expect(figure(data.serviceFigures, 'patients'), '0');
    expect(int.parse(figure(data.serviceFigures, 'lits libres')), isPositive);
    expect(data.flow.admissions, hasLength(14));
    expect(data.occupancy, isNotEmpty);
  });

  test('prioritaire non vu : alarme et « à voir maintenant »', () async {
    now = DateTime(2026, 12, 13, 10);
    await patientsSource(s, now: now).admit(fakeAdmission(level: 2));
    await patientsSource(
      s,
      now: now,
    ).admit(fakeAdmission(firstName: 'Jean', level: 0));
    now = now.add(const Duration(hours: 3));
    final data = await home.readOverview();
    expect(data.alarm!.title, startsWith('Lit A1 · non vu depuis'));
    expect(data.todos.first.reasonKind, TodoReason.notSeen);
    expect(data.todos.first.alert, isTrue);
    expect(figure(data.serviceFigures, 'patients'), '2');
    expect(data.flow.admissions.last, 2);
    expect(data.todayFigures.first.value, '2');
    expect(data.openAlerts.single.alert, 'Prioritaire non vu');
  });

  test('labo : urgent en tête, en attente ensuite', () async {
    await patientsSource(s).admit(fakeAdmission());
    final lab = labSource(s, now: () => now);
    final catalog = (await lab.readData()).catalog;
    await lab.requestExams([catalog[0].id], true);
    await lab.requestExams([catalog[1].id], false);
    final data = await home.readOverview();
    expect(data.urgentQueue.single.exam, catalog[0].name);
    expect(data.urgentQueue.single.step, 'à recevoir');
    expect(data.pendingQueue.single.exam, catalog[1].name);
    expect(data.labReminder, startsWith('rappel toutes les'));
    expect(figure(data.serviceFigures, 'examens en cours'), '2');
  });

  test('tâche avant la fin de garde, cochée depuis l’accueil', () async {
    now = DateTime(2026, 12, 13, 10);
    await patientsSource(s, now: now).admit(fakeAdmission());
    final id = await s.t.writer.insert('reminders', {
      'patient_id': s.clinical.patientId,
      'admission_id': s.clinical.admissionId,
      'title': 'Contrôler la température',
      'due_at': now.add(const Duration(minutes: 5)).toUtc(),
      'recipient_kind': 'unit_team',
    });
    var data = await home.readOverview();
    expect(data.tasks.single.id, id);
    await home.completeTask(id);
    data = await home.readOverview();
    expect(data.tasks, isEmpty);
  });
}
