import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notification_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = SystemUnseenNotificationGateway.channel;
  late List<MethodCall> calls;
  late bool allowed;
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls = [];
    allowed = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'initialize' => true,
            'requestNotificationsPermission' ||
            'areNotificationsEnabled' => allowed,
            'pendingNotificationRequests' => [
              {'id': 30000000, 'title': '', 'body': '', 'payload': ''},
              {'id': 20261213, 'title': '', 'body': '', 'payload': ''},
              {'id': 42, 'title': '', 'body': '', 'payload': ''},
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

  test('plateforme non Android : aucun faux succès', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await SystemUnseenNotificationGateway().prepare(), isFalse);
    expect(calls, isEmpty);
  });
}
