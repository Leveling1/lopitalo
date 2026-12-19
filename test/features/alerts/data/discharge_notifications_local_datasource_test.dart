import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/alerts/domain/entities/notification_target.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/discharge_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/discharge_notifications_local_datasource.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';

class _Gateway implements DischargeNotificationGateway {
  final shown = <(int, int)>[];
  final payloads = <String>[];
  final scheduled = <(int, int, tz.TZDateTime)>[];
  final cancelled = <int>[];
  bool allowed = true;
  int pendingClears = 0;
  @override
  Future<bool> prepare() async => allowed;
  @override
  Future<void> show(int id, int count, {required String payload}) async {
    shown.add((id, count));
    payloads.add(payload);
  }

  @override
  Future<void> schedule(
    int id,
    int count,
    tz.TZDateTime at, {
    required String payload,
  }) async {
    scheduled.add((id, count, at));
    payloads.add(payload);
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);
  @override
  Future<void> cancelPending() async {
    pendingClears++;
  }
}

void main() {
  late ClinicStack s;
  late _Gateway gateway;
  late DateTime now;
  late DischargeNotificationsLocalDataSource source;
  setUp(() async {
    s = await ClinicStack.create();
    final room = await s.t.manager.db.select(s.t.manager.db.rooms).getSingle();
    for (var i = 3; i <= 5; i++) {
      await s.t.writer.insert('beds', {
        'room_id': room.id,
        'label': 'A$i',
        'status': 'in_service',
      });
    }
    now = DateTime.utc(2026, 12, 13, 10);
    gateway = _Gateway();
    source = DischargeNotificationsLocalDataSource(
      manager: s.t.manager,
      current: s.current,
      gateway: gateway,
      now: () => now,
    );
  });
  tearDown(() async => s.dispose());

  Future<String> admit(DateTime? planned) async {
    await patientsSource(s).admit(fakeAdmission());
    final id = s.clinical.admissionId!;
    await s.t.writer.update('admissions', id, {
      'planned_discharge_at': planned,
    });
    return id;
  }

  test(
    'sorties du jour groupées, sans date ou séjour clôturé exclus',
    () async {
      await admit(DateTime.utc(2026, 12, 13, 22));
      await admit(DateTime.utc(2026, 12, 12, 23)); // Minuit à Kinshasa.
      await admit(null);
      final closed = await admit(DateTime.utc(2026, 12, 13));
      await s.t.writer.update('admissions', closed, {'discharged_at': now});
      await source.reconcile();
      expect(gateway.shown, [(20261213, 2)]);
      await source.reconcile();
      expect(gateway.shown, hasLength(1));
      final stays = await s.t.manager.db
          .select(s.t.manager.db.admissions)
          .get();
      expect(stays.where((s) => s.dischargedAt == null), hasLength(3));
    },
  );

  test('avant 8 h : programmation persistée, reprise sans doublon', () async {
    now = DateTime.utc(2026, 12, 13, 5);
    await admit(DateTime.utc(2026, 12, 13));
    await source.reconcile();
    expect(gateway.shown, isEmpty);
    expect(gateway.scheduled.single.$3.hour, 8);
    expect(gateway.scheduled.single.$3.location.name, 'Africa/Kinshasa');
    expect(
      NotificationTarget.decode(gateway.payloads.single),
      NotificationTarget.patients(accountId: s.current.value.accountId),
    );
    now = DateTime.utc(2026, 12, 13, 10);
    await source.reconcile();
    expect(gateway.shown, isEmpty);
    expect(gateway.scheduled, hasLength(1));
  });

  test(
    'date déplacée ou sortie réalisée : ancienne programmation annulée',
    () async {
      final id = await admit(DateTime.utc(2026, 12, 15));
      await source.reconcile();
      await s.t.writer.update('admissions', id, {
        'planned_discharge_at': DateTime.utc(2026, 12, 16),
      });
      await source.reconcile();
      expect(gateway.cancelled, contains(20261215));
      expect(gateway.scheduled.last.$1, 20261216);
      await s.t.writer.update('admissions', id, {'discharged_at': now});
      await source.reconcile();
      expect(gateway.cancelled, contains(20261216));
    },
  );

  test(
    'personnel : seuls les services autorisés alimentent le rappel',
    () async {
      await admit(DateTime.utc(2026, 12, 13));
      final me = s.current.value;
      s.current.value = CurrentAccount(
        accountId: me.accountId,
        establishmentId: me.establishmentId,
        permissions: {'patient.read'},
        wholeEstablishment: false,
        unitIds: {'autre-service'},
      );
      await source.reconcile();
      expect(gateway.shown, isEmpty);
      expect(gateway.scheduled, isEmpty);
    },
  );

  test('refus système : aucune programmation ni accusé fictif', () async {
    await admit(DateTime.utc(2026, 12, 13));
    gateway.allowed = false;
    await source.reconcile();
    expect(gateway.shown, isEmpty);
    expect(
      await s.t.manager.db.select(s.t.manager.db.scheduledNotifications).get(),
      isEmpty,
    );
    gateway.allowed = true;
    await source.reconcile();
    expect(gateway.shown, hasLength(1));
  });

  test('verrouillage conserve les rappels, déconnexion les annule', () async {
    await admit(DateTime.utc(2026, 12, 15));
    await source.reconcile();
    s.current.clear();
    await source.reconcile();
    expect(gateway.cancelled, isEmpty);
    final db = s.t.manager.db;
    await db
        .update(db.localSession)
        .write(const LocalSessionCompanion(accountId: Value(null)));
    await source.reconcile();
    expect(gateway.cancelled, [20261215]);
  });

  test(
    'base pas encore ouverte au démarrage : garde les programmations système',
    () async {
      await s.t.manager.close();
      await source.reconcile();
      expect(gateway.pendingClears, 0);
      await s.t.manager.open();
      await source.reconcile();
      await s.t.manager.close();
      await source.reconcile();
      expect(gateway.pendingClears, 1);
    },
  );
}
