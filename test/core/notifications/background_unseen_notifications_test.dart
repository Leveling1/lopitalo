import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/notifications/background_unseen_notifications.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notification_gateway.dart';
import '../../support/clinic_stack.dart';
import '../../features/patients/patients_test_stack.dart';

class _Gateway implements UnseenNotificationGateway {
  final intervals = <Duration>[];
  int clears = 0;
  @override
  Future<bool> prepare() async => true;
  @override
  Future<void> schedule(
    int id,
    DateTime first,
    Duration interval, {
    required String payload,
  }) async {
    intervals.add(interval);
  }

  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> cancelPending() async {
    clears++;
  }
}

void main() {
  late ClinicStack s;
  late _Gateway gateway;
  setUp(() async {
    s = await ClinicStack.create();
    gateway = _Gateway();
    await patientsSource(s).admit(fakeAdmission());
  });
  tearDown(() => s.dispose());

  test(
    'sans interface : relit les priorités reçues et remplace la cadence',
    () async {
      final priority = (await s.reader.stay(
        s.clinical.admissionId!,
      )).priority!.id;
      await s.t.writer.update('priority_levels', priority, {
        'default_unseen_delay_min': 20,
      });
      s.current.clear();
      expect(
        await reconcileBackgroundUnseenNotifications(
          s.t.manager,
          gateway: gateway,
        ),
        isTrue,
      );
      expect(gateway.intervals, [const Duration(minutes: 20)]);
      await s.t.writer.update('priority_levels', priority, {
        'default_unseen_delay_min': 45,
      });
      expect(
        await reconcileBackgroundUnseenNotifications(
          s.t.manager,
          gateway: gateway,
        ),
        isTrue,
      );
      expect(gateway.intervals.last, const Duration(minutes: 45));
    },
  );

  test(
    'compte suspendu : retire les alarmes et leurs programmations locales',
    () async {
      await reconcileBackgroundUnseenNotifications(
        s.t.manager,
        gateway: gateway,
      );
      await s.t.writer.update('accounts', s.current.value.accountId, {
        'status': 'suspended',
      });
      expect(
        await reconcileBackgroundUnseenNotifications(
          s.t.manager,
          gateway: gateway,
        ),
        isTrue,
      );
      expect(gateway.clears, 1);
      expect(
        await s.t.manager.db
            .select(s.t.manager.db.scheduledNotifications)
            .get(),
        isEmpty,
      );
    },
  );
}
