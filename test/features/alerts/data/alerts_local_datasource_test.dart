import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_local_datasource.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';

import '../../../support/clinic_stack.dart';
import '../../lab/lab_test_stack.dart';
import '../../patients/patients_test_stack.dart';
import '../alerts_test_stack.dart';

void main() {
  late ClinicStack s;
  late AlertsLocalDataSource alerts;
  late DateTime now;

  setUp(() async {
    s = await ClinicStack.create();
    now = DateTime.now();
    alerts = alertsSource(s, now: () => now);
  });
  tearDown(() async => s.dispose());

  test(
    'réponse libre au demandeur : reste disponible après 24 h et sortie',
    () async {
      await patientsSource(s).admit(fakeAdmission());
      final lab = labSource(s, now: () => now);
      await lab.requestExams([], false, examNames: ['Examen fictif libre']);
      final request = (await lab.readData()).entry!;
      await lab.recordResult(request.requestId, {}, 'Réponse fictive libre');
      now = now.add(const Duration(days: 2));
      await s.t.writer.update('admissions', s.clinical.admissionId!, {
        'discharged_at': now.toUtc(),
      });
      final data = await alerts.readData();
      final response = data.alerts.singleWhere(
        (a) => a.kind == AlertKind.result,
      );
      expect(response.notified, 'Moi');
      expect(response.patient, 'Testeur Paul');
      expect(response.subtitle, contains('réponse disponible'));
      expect(response.subtitle, isNot(contains('normales')));
      await alerts.open(response);
      expect(
        (await alerts.readData()).alerts.where(
          (a) => a.kind == AlertKind.result,
        ),
        isEmpty,
      );
    },
  );

  test('service vide : aucune alerte', () async {
    final data = await alerts.readData();
    expect(data.alerts, isEmpty);
    expect(data.detail, isNull);
    expect(data.tabs.first, 'À traiter · 0');
    expect(data.settings.map((x) => x.label), contains('Patient non vu'));
  });

  test('prioritaire non vu : un suivi clinique fait partir l’alerte', () async {
    // Niveau 2 : « Prioritaire » dans le modèle.
    final admission = await patientsSource(s).admit(fakeAdmission(level: 2));
    now = now.add(const Duration(hours: 6));
    var data = await alerts.readData();
    final alert = data.alerts.firstWhere((a) => a.kind == AlertKind.notSeen);
    expect(alert.urgent, isTrue);
    expect(alert.subtitle, startsWith('A1 · Testeur Paul · depuis'));
    expect(data.detail!.alert.id, alert.id);
    expect(data.detail!.facts.first.$1, 'Dernière visite');

    await patientsSource(s, now: now).addClinicalFollowup(
      ClinicalFollowupInput(admission, {
        ClinicalSection.monitoring: 'Surveillance fictive',
      }),
    );
    data = await alerts.readData();
    expect(data.alerts.where((a) => a.kind == AlertKind.notSeen), isEmpty);
    expect((await s.reader.stay(admission)).lastSeenAt, now.toUtc());
  });

  test('examen urgent : alerte, repoussée, puis reçue', () async {
    await patientsSource(s).admit(fakeAdmission());
    final lab = labSource(s, now: () => now);
    final catalog = (await lab.readData()).catalog;
    await lab.requestExams([catalog.first.id], true);
    var data = await alerts.readData();
    final exam = data.alerts.firstWhere((a) => a.kind == AlertKind.urgentExam);
    expect(data.examReminder!.exam, catalog.first.name);

    await alerts.snooze(exam.id, 10);
    data = await alerts.readData();
    expect(data.alerts.where((a) => a.id == exam.id), isEmpty);
    now = now.add(const Duration(minutes: 11));
    data = await alerts.readData();
    expect(data.alerts.where((a) => a.id == exam.id), hasLength(1));

    await alerts.receiveExam(data.examReminder!);
    data = await alerts.readData();
    expect(data.alerts.where((a) => a.kind == AlertKind.urgentExam), isEmpty);
  });

  test(
    'sortie prévue : signalée dès le jour prévu, sans fermer le séjour',
    () async {
      await patientsSource(s).admit(fakeAdmission());
      final id = s.clinical.admissionId!;
      now = DateTime.utc(2026, 12, 13, 6);
      await s.t.writer.update('admissions', id, {
        'planned_discharge_at': DateTime.utc(2026, 12, 13, 20),
      });
      var data = await alerts.readData();
      final today = data.alerts.singleWhere(
        (a) => a.kind == AlertKind.dischargeOverdue,
      );
      expect(today.title, 'Sortie prévue aujourd’hui');
      expect((await s.reader.stay(id)).admission.dischargedAt, isNull);
      now = DateTime.utc(2026, 12, 14, 6);
      data = await alerts.readData();
      final late = data.alerts.singleWhere(
        (a) => a.kind == AlertKind.dischargeOverdue,
      );
      expect(late.title, 'Sortie prévue dépassée');
      expect(late.id, isNot(today.id));
      await s.t.writer.update('admissions', id, {'planned_discharge_at': null});
      expect(
        (await alerts.readData()).alerts.where(
          (a) => a.kind == AlertKind.dischargeOverdue,
        ),
        isEmpty,
      );
    },
  );

  test('rappel créé : alerte à son heure', () async {
    await patientsSource(s).admit(fakeAdmission());
    var data = await alerts.readData();
    await alerts.createReminder(
      text: 'Contrôler la température',
      dueAt: data.newWhenTimes.first,
      repeatMin: null,
      recipient: ReminderRecipient.me,
    );
    expect(
      (await alerts.readData()).alerts.where(
        (a) => a.kind == AlertKind.reminder,
      ),
      isEmpty,
    );
    now = now.add(const Duration(hours: 2));
    data = await alerts.readData();
    final reminder = data.alerts.firstWhere(
      (a) => a.kind == AlertKind.reminder,
    );
    expect(reminder.subtitle, 'Contrôler la température · A1');
    expect(reminder.notified, 'Moi');
  });

  test('rappels autour de minuit : le plus ancien reste en premier', () async {
    await patientsSource(s).admit(fakeAdmission());
    final before = DateTime(2026, 12, 12, 23, 50);
    final after = DateTime(2026, 12, 13, 0, 10);
    for (final at in [after, before]) {
      await alerts.createReminder(
        text: at == before ? 'Avant minuit' : 'Après minuit',
        dueAt: at,
        repeatMin: null,
        recipient: ReminderRecipient.me,
      );
    }
    now = DateTime(2026, 12, 13, 0, 30);
    final reminders = (await alerts.readData()).alerts
        .where((a) => a.kind == AlertKind.reminder)
        .toList();
    expect(reminders.map((a) => a.triggeredAt), [
      before.toUtc(),
      after.toUtc(),
    ]);
    expect(reminders.first.subtitle, startsWith('Avant minuit'));
  });

  test('règle coupée : plus d’alerte de ce type', () async {
    await patientsSource(s).admit(fakeAdmission(level: 2));
    now = now.add(const Duration(hours: 6));
    var data = await alerts.readData();
    final rule = data.settings.firstWhere((x) => x.label == 'Patient non vu');
    await alerts.setRule(rule.id, false);
    data = await alerts.readData();
    expect(data.alerts.where((a) => a.kind == AlertKind.notSeen), isEmpty);
  });

  test(
    'rappel pour un autre patient sans déplacer le dossier ouvert',
    () async {
      await patientsSource(s).admit(fakeAdmission(firstName: 'Alice'));
      final first = s.clinical.admissionId!;
      await patientsSource(s).admit(fakeAdmission(firstName: 'Benoît'));
      final opened = s.clinical.admissionId!;
      final data = await alerts.readData();
      expect(data.reminderPatients, hasLength(2));
      await alerts.createReminder(
        admissionId: first,
        text: 'Contrôle',
        dueAt: now,
        repeatMin: null,
        recipient: ReminderRecipient.me,
      );
      final row = await s.t.manager.db
          .select(s.t.manager.db.reminders)
          .getSingle();
      expect(row.admissionId, first);
      expect(s.clinical.admissionId, opened);
    },
  );

  test('séjour sélectionné introuvable : rappel refusé', () async {
    await patientsSource(s).admit(fakeAdmission());
    await expectLater(
      alerts.createReminder(
        admissionId: 'absent',
        text: 'Contrôle',
        dueAt: now,
        repeatMin: null,
        recipient: ReminderRecipient.me,
      ),
      throwsA(isA<AlertActionException>()),
    );
  });

  test('sons : conservés sur l’appareil sans journal synchronisé', () async {
    final db = s.t.manager.db;
    final before = (await db.select(db.ops).get()).length;
    expect(
      (await alerts.readData()).soundSettings.every((x) => x.value),
      isTrue,
    );
    await alerts.setDeviceSetting('vibrate', false);
    await alerts.setDeviceSetting('sound_in_silent', false);
    final reopened = alertsSource(s);
    expect(
      (await reopened.readData()).soundSettings.every((x) => !x.value),
      isTrue,
    );
    // Même après un changement de session, la préférence reste celle du téléphone.
    s.current.clear();
    expect(
      (await reopened.readData()).soundSettings.every((x) => !x.value),
      isTrue,
    );
    await reopened.setDeviceSetting('vibrate', true);
    expect((await reopened.readData()).soundSettings.first.value, isTrue);
    expect((await db.select(db.ops).get()).length, before);
    expect(await db.select(db.notifications).get(), hasLength(2));
    await expectLater(
      reopened.setDeviceSetting('inconnu', false),
      throwsA(isA<AlertActionException>()),
    );
  });

  test('sans dossier ouvert : rappel refusé', () async {
    await expectLater(
      alerts.createReminder(
        text: 'Texte',
        dueAt: now,
        repeatMin: null,
        recipient: ReminderRecipient.team,
      ),
      throwsA(isA<AlertActionException>()),
    );
  });
}
