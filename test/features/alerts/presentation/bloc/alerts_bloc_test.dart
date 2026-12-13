import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/alerts/data/repositories/alerts_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/usecases/alerts_usecases.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';

import '../../../../support/clinic_stack.dart';
import '../../../patients/patients_test_stack.dart';
import '../../alerts_test_stack.dart';

void main() {
  late ClinicStack s;
  late AlertsBloc bloc;
  late DateTime now;

  setUp(() async {
    s = await ClinicStack.create();
    now = DateTime.now();
    await patientsSource(s).admit(fakeAdmission(level: 2));
    s.clinical.clear();
    final r = AlertsRepositoryImpl(alertsSource(s, now: () => now));
    bloc = AlertsBloc(
      getAlertsData: GetAlertsData(r, s.current),
      markSeen: MarkAlertSeen(r, s.current),
      openAlert: OpenAlert(r, s.current),
      receiveExam: ReceiveUrgentExam(r, s.current),
      snooze: SnoozeAlert(r, s.current),
      createReminder: CreateReminder(r, s.current),
      setRule: SetAlertRule(r, s.current),
      resolveTime: ResolveReminderTime(now: () => now),
      watch: WatchClinicalChanges(s.clinical),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<AlertsState> next(bool Function(AlertsState) test) =>
      bloc.stream.firstWhere(test);

  test(
    'le raccourci direction ouvre les alertes de tous les services et revient à traiter',
    () async {
      final firstUnit = (await s.reader.activeUnit())!.id;
      final otherUnit = await s.t.writer.insert('units', {
        'kind': 'care',
        'name': 'Service fictif secondaire',
      });
      final room = await s.t.writer.insert('rooms', {
        'unit_id': otherUnit,
        'name': 'Salle fictive',
      });
      await s.t.writer.insert('beds', {'room_id': room, 'label': 'T1'});
      s.clinical.unitId = otherUnit;
      await patientsSource(s).admit(fakeAdmission());
      s.clinical.unitId = firstUnit;
      now = now.add(const Duration(hours: 6));
      bloc.add(const AlertsRequested(hospital: true));
      final hospital = await next(
        (x) =>
            x.status == LoadStatus.success &&
            x.data!.service == 'Tout l’hôpital',
      );
      expect(
        hospital.data!.alerts.where((a) => a.kind == AlertKind.notSeen),
        hasLength(2),
      );
      bloc.add(const AlertsTabChanged(handled: true));
      await next((x) => x.showHandled);
      bloc.add(const AlertsRequested(hospital: false));
      final unit = await next(
        (x) =>
            x.status == LoadStatus.success &&
            x.data!.service != 'Tout l’hôpital',
      );
      expect(unit.showHandled, isFalse);
      expect(
        unit.data!.alerts.where((a) => a.kind == AlertKind.notSeen),
        hasLength(1),
      );
    },
  );

  test('alerte touchée : son patient devient le dossier ouvert', () async {
    now = now.add(const Duration(hours: 6));
    bloc.add(const AlertsRequested());
    final loaded = await next(
      (x) => x.status == LoadStatus.success && x.data!.alerts.isNotEmpty,
    );
    final alert = loaded.data!.alerts.first;
    expect(alert.kind, AlertKind.notSeen);
    bloc.add(AlertSelected(alert));
    await next((x) => x.selectedId == alert.id);
    expect(s.clinical.admissionId, alert.admissionId);
  });

  test('heure libre et patient choisi sont transmis au rappel', () async {
    bloc.add(const AlertsRequested());
    final loaded = await next((s) => s.status == LoadStatus.success);
    final patient = loaded.data!.reminderPatients.single;
    bloc.add(
      AlertReminderDraftChanged(
        text: 'Contrôle libre',
        admissionId: patient.admissionId,
      ),
    );
    await next((s) => s.draft.text.isNotEmpty);
    bloc.add(const AlertReminderTimeChosen(23, 47));
    final timed = await next((s) => s.draft.customTime != null);
    expect(timed.draft.customTime!.hour, 23);
    expect(timed.draft.customTime!.minute, 47);
    bloc.add(const AlertReminderSubmitted());
    await next((s) => s.actionStatus == LoadStatus.success);
    final row = await s.t.manager.db
        .select(s.t.manager.db.reminders)
        .getSingle();
    expect(row.dueAt, timed.draft.customTime!.toUtc());
    expect(row.admissionId, patient.admissionId);
    expect(s.clinical.admissionId, isNull);
    bloc.add(const AlertReminderStarted());
    await next((s) => s.draft.customTime == null);
    expect(bloc.state.draft.text, isEmpty);
  });

  test('interrupteurs son et vibration : état local actualisé', () async {
    bloc.add(const AlertsRequested());
    var loaded = await next((s) => s.status == LoadStatus.success);
    for (final id in ['vibrate', 'sound_in_silent']) {
      final setting = loaded.data!.soundSettings.firstWhere((s) => s.id == id);
      bloc.add(AlertRuleToggled(setting));
      loaded = await next(
        (s) =>
            s.actionStatus == LoadStatus.success &&
            s.data!.soundSettings.firstWhere((x) => x.id == id).value == false,
      );
    }
    expect(loaded.data!.soundSettings.every((s) => !s.value), isTrue);
  });

  test('règle verrouillée : refusée', () async {
    bloc.add(const AlertsRequested());
    final loaded = await next((x) => x.status == LoadStatus.success);
    final locked = loaded.data!.settings.firstWhere((x) => x.locked);
    bloc.add(AlertRuleToggled(locked));
    final failed = await next((x) => x.actionStatus == LoadStatus.failure);
    expect(failed.actionFailure!.message, 'Ce réglage ne peut pas changer.');
  });
}
