import 'package:lopitalo/core/notifications/background_lab_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/lab_result_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/lab_result_notifications_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/lab_result_notifications_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/entities/notification_target.dart';
import 'package:lopitalo/features/alerts/domain/usecases/reconcile_lab_result_notifications.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/lab_result_notifications_cubit.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';
import '../../lab/lab_test_stack.dart';

class FakeGateway implements LabResultNotificationGateway {
  final shown = <int>[];
  final payloads = <String>[];
  bool fail = false;
  bool allowed = true;
  @override
  Future<bool> show(int id, {required String payload}) async {
    if (fail) throw StateError('Échec fictif');
    if (!allowed) return false;
    shown.add(id);
    payloads.add(payload);
    return true;
  }
}

void main() {
  late ClinicStack s;
  late FakeGateway gateway;
  late LabResultNotificationsLocalDataSource source;
  late ReconcileLabResultNotifications reconcile;
  late CurrentAccount requester;

  setUp(() async {
    s = await ClinicStack.create();
    await patientsSource(s).admit(fakeAdmission());
    requester = s.current.value;
    gateway = FakeGateway();
    source = LabResultNotificationsLocalDataSource(
      manager: s.t.manager,
      current: s.current,
      gateway: gateway,
    );
    reconcile = ReconcileLabResultNotifications(
      LabResultNotificationsRepositoryImpl(source),
    );
    final lab = labSource(s);
    await lab.requestExams([], false, examNames: ['Examen fictif']);
    final request = (await lab.readData()).entry!;
    await lab.recordResult(request.requestId, {}, 'Réponse fictive');
  });
  tearDown(() => s.dispose());

  test('réveil push et application simultanés : un seul affichage', () async {
    await Future.wait([
      source.reconcile(),
      reconcileBackgroundLabNotifications(s.t.manager, gateway: gateway),
    ]);
    expect(gateway.shown, hasLength(1));
    final db = s.t.manager.db;
    expect(await db.select(db.scheduledNotifications).get(), isEmpty);
  });

  test(
    'réveil push : affiche le résultat sans écran, puis ignore le doublon',
    () async {
      expect(
        await reconcileBackgroundLabNotifications(
          s.t.manager,
          gateway: gateway,
        ),
        isTrue,
      );
      expect(gateway.shown, hasLength(1));
      await source.reconcile();
      expect(gateway.shown, hasLength(1));
    },
  );

  test('réveil push : session verrouillée ou appareil révoqué', () async {
    await s.sessions.setAccount(requester.accountId);
    await reconcileBackgroundLabNotifications(s.t.manager, gateway: gateway);
    await s.sessions.setAccount(
      requester.accountId,
      unlockedUntil: DateTime.now(),
    );
    await s.t.manager.db.customStatement(
      "UPDATE devices SET revoked_at='2026-01-01T00:00:00Z'",
    );
    await reconcileBackgroundLabNotifications(s.t.manager, gateway: gateway);
    expect(gateway.shown, isEmpty);
  });

  test(
    'notification au demandeur, persistée et sans doublon après reprise',
    () async {
      expect((await reconcile(NoParams())).isRight(), isTrue);
      await reconcile(NoParams());
      final restarted = LabResultNotificationsLocalDataSource(
        manager: s.t.manager,
        current: s.current,
        gateway: gateway,
      );
      await restarted.reconcile();
      expect(gateway.shown, hasLength(1));
      final saved = await s.t.manager.db
          .select(s.t.manager.db.notifications)
          .get();
      expect(saved.single.accountId, requester.accountId);
      expect(saved.single.refTable, 'exam_results');
      expect(saved.single.body, isNot(contains('Réponse fictive')));
      expect(saved.single.patientId, s.clinical.patientId);
      expect(
        NotificationTarget.decode(gateway.payloads.single),
        NotificationTarget.patient(
          accountId: requester.accountId,
          patientId: s.clinical.patientId!,
          admissionId: s.clinical.admissionId,
        ),
      );
      expect(gateway.payloads.single, isNot(contains('Réponse fictive')));
    },
  );

  test(
    'autre compte : aucune notification ; connexion du demandeur : notification',
    () async {
      s.current.value = CurrentAccount(
        accountId: 'autre-compte-fictif',
        establishmentId: requester.establishmentId,
        permissions: requester.permissions,
        wholeEstablishment: true,
        unitIds: {},
      );
      await source.reconcile();
      expect(gateway.shown, isEmpty);
      s.current.value = requester;
      await source.reconcile();
      expect(gateway.shown, hasLength(1));
    },
  );

  test(
    'autorisation refusée puis accordée : résultat conservé pour réessai',
    () async {
      gateway.allowed = false;
      expect((await reconcile(NoParams())).isRight(), isTrue);
      expect(gateway.shown, isEmpty);
      expect(
        await s.t.manager.db.select(s.t.manager.db.notifications).get(),
        isEmpty,
      );
      gateway.allowed = true;
      await reconcile(NoParams());
      await reconcile(NoParams());
      expect(gateway.shown, hasLength(1));
    },
  );

  test('verrouillage : aucune notification', () async {
    s.current.clear();
    await source.reconcile();
    expect(gateway.shown, isEmpty);
  });

  test(
    'échec système : Failure puis nouvelle tentative sans perdre la réponse',
    () async {
      gateway.fail = true;
      expect((await reconcile(NoParams())).isLeft(), isTrue);
      expect(
        await s.t.manager.db.select(s.t.manager.db.notifications).get(),
        isEmpty,
      );
      gateway.fail = false;
      expect((await reconcile(NoParams())).isRight(), isTrue);
      expect(gateway.shown, hasLength(1));
    },
  );

  test(
    'écoute globale : résultat reçu et sessions relus sans doublons',
    () async {
      final cubit = LabResultNotificationsCubit(
        reconcile,
        WatchClinicalChanges(s.clinical),
      );
      await cubit.refresh();
      s.clinical.notify(ClinicalChange.data);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await cubit.refresh();
      expect(gateway.shown, hasLength(1));
      await cubit.close();
    },
  );
}
