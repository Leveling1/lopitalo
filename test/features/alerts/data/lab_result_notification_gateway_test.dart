import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/lab_result_notification_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<String> calls;
  late bool allowed;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls = [];
    allowed = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return switch (call.method) {
            'initialize' => true,
            'requestNotificationsPermission' ||
            'areNotificationsEnabled' => allowed,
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
    'Android : refus, activation externe puis affichage sans redemande',
    () async {
      final gateway = SystemLabResultNotificationGateway();
      expect(await gateway.show(42, payload: 'x'), isFalse);
      expect(calls, isNot(contains('show')));
      allowed = true;
      expect(await gateway.show(42, payload: 'x'), isTrue);
      expect(calls.where((c) => c == 'show'), hasLength(1));
      expect(
        calls.where((c) => c == 'requestNotificationsPermission'),
        hasLength(1),
      );
      expect(calls.where((c) => c == 'initialize'), hasLength(1));
    },
  );

  test('plateforme sans notifications : aucun faux succès', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(
      await SystemLabResultNotificationGateway().show(42, payload: 'x'),
      isFalse,
    );
    expect(calls, isEmpty);
  });
}
