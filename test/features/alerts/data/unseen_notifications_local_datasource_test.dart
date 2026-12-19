import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notifications_local_datasource.dart';
import 'package:lopitalo/features/alerts/domain/entities/notification_target.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';

class _Gateway implements UnseenNotificationGateway {
  final scheduled = <(int, DateTime, Duration)>[];
  final payloads = <String>[];
  final cancelled = <int>[];
  bool allowed = true;
  int clears = 0;
  @override
  Future<bool> prepare() async => allowed;
  @override
  Future<void> schedule(
    int id,
    DateTime first,
    Duration interval, {
    required String payload,
  }) async {
    scheduled.add((id, first, interval));
    payloads.add(payload);
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);
  @override
  Future<void> cancelPending() async {
    clears++;
  }
}

void main() {
  late ClinicStack s;
  late _Gateway gateway;
  late UnseenNotificationsLocalDataSource source;
  late DateTime now;
  late String admission;
  late String priority;
  setUp(() async {
    s = await ClinicStack.create();
    now = DateTime.utc(2026, 12, 13, 10);
    await patientsSource(s, now: now).admit(fakeAdmission());
    admission = s.clinical.admissionId!;
    priority = (await s.reader.stay(admission)).priority!.id;
    await s.t.writer.update('priority_levels', priority, {
      'default_unseen_delay_min': 60,
    });
    gateway = _Gateway();
    source = UnseenNotificationsLocalDataSource(
      manager: s.t.manager,
      current: s.current,
      reader: s.reader,
      gateway: gateway,
      now: () => now,
    );
  });
  tearDown(() => s.dispose());

  test('le rappel vise le séjour, sans donnée clinique', () async {
    await source.reconcile();
    final patient = (await s.reader.stay(admission)).patient;
    expect(
      NotificationTarget.decode(gateway.payloads.single),
      NotificationTarget.patient(
        accountId: s.current.value.accountId,
        patientId: patient.id,
        admissionId: admission,
      ),
    );
    expect(gateway.payloads.single, isNot(contains(patient.lastName)));
  });

  test('cadence persistée, reprise sans repousser ni dupliquer', () async {
    await source.reconcile();
    expect(gateway.scheduled.single.$2, now.add(const Duration(hours: 1)));
    expect(gateway.scheduled.single.$3, const Duration(hours: 1));
    now = now.add(const Duration(hours: 4));
    await source.reconcile();
    expect(gateway.scheduled, hasLength(1));
    final restored = UnseenNotificationsLocalDataSource(
      manager: s.t.manager,
      current: s.current,
      reader: s.reader,
      gateway: gateway,
      now: () => now,
    );
    await restored.reconcile();
    expect(gateway.scheduled, hasLength(1));
  });

  test(
    'délai raccourci, rallongé puis aucune : anciennes alarmes retirées',
    () async {
      await source.reconcile();
      now = now.add(const Duration(minutes: 20));
      await s.t.writer.update('priority_levels', priority, {
        'default_unseen_delay_min': 10,
      });
      await source.reconcile();
      expect(gateway.cancelled, contains(gateway.scheduled.first.$1));
      expect(gateway.scheduled.last.$2, now.add(const Duration(seconds: 1)));
      expect(gateway.scheduled.last.$3, const Duration(minutes: 10));
      await s.t.writer.update('priority_levels', priority, {
        'default_unseen_delay_min': 120,
      });
      await source.reconcile();
      expect(gateway.scheduled.last.$2, DateTime.utc(2026, 12, 13, 12));
      await s.t.writer.update('priority_levels', priority, {
        'default_unseen_delay_min': null,
      });
      await source.reconcile();
      expect(
        await s.t.manager.db
            .select(s.t.manager.db.scheduledNotifications)
            .get(),
        isEmpty,
      );
    },
  );

  test('nouveau statut clinique : nouvelle cadence depuis ce suivi', () async {
    await source.reconcile();
    final levels = await s.t.manager.db
        .select(s.t.manager.db.priorityLevels)
        .get();
    final next = levels.firstWhere((p) => p.id != priority);
    await s.t.writer.update('priority_levels', next.id, {
      'default_unseen_delay_min': 15,
    });
    now = now.add(const Duration(minutes: 5));
    await patientsSource(s, now: now).addClinicalFollowup(
      ClinicalFollowupInput(admission, {}, priorityId: next.id),
    );
    await source.reconcile();
    expect(gateway.cancelled, hasLength(1));
    expect(gateway.scheduled.last.$2, now.add(const Duration(minutes: 15)));
    expect(gateway.scheduled.last.$3, const Duration(minutes: 15));
  });

  test('nouveau relevé : échéance recalculée ; sortie : arrêt', () async {
    await source.reconcile();
    now = now.add(const Duration(minutes: 30));
    await s.t.writer.insert('vital_readings', {
      'patient_id': s.clinical.patientId!,
      'admission_id': admission,
      'taken_at': now,
      'taken_by': s.current.value.accountId,
    });
    await source.reconcile();
    expect(gateway.scheduled.last.$2, now.add(const Duration(hours: 1)));
    await s.t.writer.update('admissions', admission, {'discharged_at': now});
    await source.reconcile();
    expect(
      await s.t.manager.db.select(s.t.manager.db.scheduledNotifications).get(),
      isEmpty,
    );
  });

  test(
    'règle désactivée retire les rappels ; réactivation les reprend',
    () async {
      await source.reconcile();
      final rules = await s.t.manager.db
          .select(s.t.manager.db.alertRules)
          .get();
      final rule = rules.firstWhere((r) => r.alertType == 'unseen');
      await s.t.writer.update('alert_rules', rule.id, {'enabled': false});
      await source.reconcile();
      expect(gateway.cancelled, hasLength(1));
      await s.t.writer.update('alert_rules', rule.id, {'enabled': true});
      await source.reconcile();
      expect(gateway.scheduled, hasLength(2));
    },
  );

  test(
    'deux patients : identifiants distincts et annulation indépendante',
    () async {
      await patientsSource(s, now: now).admit(fakeAdmission());
      await source.reconcile();
      expect(gateway.scheduled, hasLength(2));
      expect(gateway.scheduled.map((n) => n.$1).toSet(), hasLength(2));
      await s.t.writer.update('admissions', admission, {'discharged_at': now});
      await source.reconcile();
      expect(gateway.cancelled, hasLength(1));
      expect(
        await s.t.manager.db
            .select(s.t.manager.db.scheduledNotifications)
            .get(),
        hasLength(1),
      );
    },
  );

  test('refus puis autorisation : reprise sans accusé fictif', () async {
    gateway.allowed = false;
    await source.reconcile();
    expect(gateway.scheduled, isEmpty);
    gateway.allowed = true;
    await source.reconcile();
    expect(gateway.scheduled, hasLength(1));
    gateway.allowed = false;
    await source.reconcile();
    expect(gateway.cancelled, hasLength(1));
  });

  test('perte de périmètre annule les alarmes', () async {
    await source.reconcile();
    final me = s.current.value;
    s.current.value = CurrentAccount(
      accountId: me.accountId,
      establishmentId: me.establishmentId,
      permissions: {'patient.read'},
      wholeEstablishment: false,
      unitIds: {'ailleurs'},
    );
    await source.reconcile();
    expect(gateway.cancelled, hasLength(1));
  });

  test('verrouillage conserve ; déconnexion annule', () async {
    await source.reconcile();
    s.current.clear();
    await source.reconcile();
    expect(gateway.cancelled, isEmpty);
    final db = s.t.manager.db;
    await db
        .update(db.localSession)
        .write(const LocalSessionCompanion(accountId: Value(null)));
    await source.reconcile();
    expect(gateway.cancelled, hasLength(1));
  });

  test(
    'démarrage base fermée conserve ; fermeture après session annule',
    () async {
      await s.t.manager.close();
      await source.reconcile();
      expect(gateway.clears, 0);
      await s.t.manager.open();
      await source.reconcile();
      await s.t.manager.close();
      await source.reconcile();
      expect(gateway.clears, 1);
    },
  );
}
