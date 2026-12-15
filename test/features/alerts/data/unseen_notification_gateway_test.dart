import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notifications_local_datasource.dart';
import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = SystemUnseenNotificationGateway.channel;
  late List<MethodCall> calls;
  late bool allowed;
  late List<int> pending;
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls = [];
    pending = [30000000, 40000000, 20261213, 42];
    allowed = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'initialize' => true,
            'requestNotificationsPermission' ||
            'areNotificationsEnabled' => allowed,
            'requestPermissions' => allowed,
            'checkPermissions' => {
              'isEnabled': allowed,
              'isAlertEnabled': allowed,
            },
            'pendingNotificationRequests' => [
              for (final id in pending)
                {'id': id, 'title': '', 'body': '', 'payload': ''},
            ],
            _ => null,
          };
        });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'protocole Android : première échéance et répétition persistante ancrées',
    () async {
      final gateway = SystemUnseenNotificationGateway();
      expect(await gateway.prepare(), isTrue);
      final first = DateTime.utc(2026, 12, 13, 11, 15);
      await gateway.schedule(30000000, first, const Duration(minutes: 15));
      final args = calls.last.arguments as Map;
      expect(calls.last.method, 'periodicallyShowWithDuration');
      expect(args['calledAt'], first.millisecondsSinceEpoch);
      expect(args['repeatIntervalMilliseconds'], 900000);
      final details = args['platformSpecifics'] as Map;
      expect(details['scheduleMode'], 'inexactAllowWhileIdle');
      expect(details['channelId'], 'unseen_patients_v1');
      expect(args['payload'], isEmpty);
    },
  );

  test('refus et réactivation : relit le droit sans redemander', () async {
    final gateway = SystemUnseenNotificationGateway();
    allowed = false;
    expect(await gateway.prepare(), isFalse);
    allowed = true;
    expect(await gateway.prepare(), isTrue);
    expect(
      calls.where((c) => c.method == 'requestNotificationsPermission'),
      hasLength(1),
    );
  });

  test('annulation limitée aux alarmes des patients non vus', () async {
    await SystemUnseenNotificationGateway().cancelPending();
    final cancelled = calls.where((c) => c.method == 'cancel').toList();
    expect(cancelled, hasLength(1));
    expect(cancelled.single.arguments['id'], 30000000);
  });

  test(
    'arrière-plan : vérifie le droit sans demander une permission',
    () async {
      final gateway = SystemUnseenNotificationGateway(requestPermission: false);
      expect(await gateway.prepare(), isTrue);
      expect(
        calls.where((c) => c.method == 'requestNotificationsPermission'),
        isEmpty,
      );
    },
  );

  group('iPhone', () {
    final now = DateTime.utc(2099, 12, 15, 10);
    const interval = Duration(minutes: 10);
    const id = 30000001;
    late SystemUnseenNotificationGateway gateway;
    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();
      gateway = SystemUnseenNotificationGateway(now: () => now);
    });

    test('10 minutes hors ligne, sans demande en arrière-plan', () async {
      gateway = SystemUnseenNotificationGateway(
        now: () => now,
        requestPermission: false,
      );
      expect(await gateway.prepare(), isTrue);
      expect(calls.any((c) => c.method == 'requestPermissions'), isFalse);
      expect(gateway.hasSchedule(id), isFalse);
      await gateway.schedule(id, now.add(interval), interval);
      expect(gateway.hasSchedule(id), isTrue);
      expect(calls.last.method, 'periodicallyShowWithDuration');
      expect(calls.last.arguments['repeatIntervalMilliseconds'], 600000);
      expect(calls.last.arguments['payload'], isEmpty);
      expect(calls.where((c) => c.method == 'zonedSchedule'), isEmpty);
    });
    test(
      'synchronisation après quatre minutes et annulation du suivi',
      () async {
        await gateway.prepare();
        await gateway.schedule(
          id,
          now.add(const Duration(minutes: 6)),
          interval,
        );
        expect(calls.last.method, 'zonedSchedule');
        expect(
          calls.last.arguments['scheduledDateTime'],
          startsWith('2099-12-15T10:06'),
        );
        await gateway.cancel(id);
        expect(
          calls.where((c) => c.method == 'cancel').map((c) => c.arguments),
          [id, 40000001],
        );
        expect(gateway.hasSchedule(id), isFalse);
      },
    );
    test('seuil dépassé, un seul rappel immédiat puis répétition', () async {
      await gateway.prepare();
      await gateway.schedule(id, now.add(const Duration(seconds: 1)), interval);
      expect(calls.where((c) => c.method == 'show'), hasLength(1));
      expect(
        calls.where((c) => c.method == 'periodicallyShowWithDuration'),
        hasLength(1),
      );
    });
    test(
      'autorisation rétablie et déconnexion sans effacer les sorties',
      () async {
        allowed = false;
        expect(await gateway.prepare(), isFalse);
        allowed = true;
        expect(await gateway.prepare(), isTrue);
        expect(
          calls.where((c) => c.method == 'requestPermissions'),
          hasLength(1),
        );
        await gateway.cancelPending();
        expect(
          calls.where((c) => c.method == 'cancel').map((c) => c.arguments),
          [30000000, 40000000],
        );
      },
    );
    test(
      'réouverture sans doublon et restauration après retrait par iOS',
      () async {
        final clinic = await ClinicStack.create();
        addTearDown(clinic.dispose);
        await patientsSource(clinic, now: now).admit(fakeAdmission());
        final stay = await clinic.reader.stay(clinic.clinical.admissionId!);
        await clinic.t.writer.update('priority_levels', stay.priority!.id, {
          'default_unseen_delay_min': 10,
        });
        Future<void> reopen() => UnseenNotificationsLocalDataSource(
          manager: clinic.t.manager,
          current: clinic.current,
          reader: clinic.reader,
          gateway: SystemUnseenNotificationGateway(now: () => now),
          now: () => now,
        ).reconcile();
        pending = [42];
        final repeats = calls.where(
          (c) => c.method == 'periodicallyShowWithDuration',
        );
        await reopen();
        expect(repeats.single.arguments['repeatIntervalMilliseconds'], 600000);
        final scheduledId = repeats.single.arguments['id'] as int;
        pending.add(scheduledId);
        await reopen();
        expect(repeats, hasLength(1));
        pending.remove(scheduledId);
        await reopen();
        expect(repeats, hasLength(2));
        expect(repeats.last.arguments['id'], scheduledId);
      },
    );
    test('aucune éviction si le téléphone est à capacité', () async {
      pending = List.generate(64, (i) => i);
      await gateway.prepare();
      await expectLater(
        gateway.schedule(id, now.add(interval), interval),
        throwsStateError,
      );
      expect(calls.last.method, 'pendingNotificationRequests');
    });
  });

  test('plateforme non mobile : aucun faux succès', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(await SystemUnseenNotificationGateway().prepare(), isFalse);
    expect(calls, isEmpty);
  });
}
