import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/lab_result_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/notification_taps_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/repositories/notification_taps_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/entities/notification_target.dart';
import 'package:lopitalo/features/alerts/domain/usecases/notification_taps.dart';
import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late ClinicStack s;
  late NotificationTapsLocalDataSource source;
  late OpenNotificationTarget open;
  late CurrentAccount account;
  late String patient;
  late String admission;

  setUp(() async {
    s = await ClinicStack.create();
    await patientsSource(s).admit(fakeAdmission());
    patient = s.clinical.patientId!;
    admission = s.clinical.admissionId!;
    account = s.current.value;
    s.clinical
      ..patientId = null
      ..admissionId = null;
    source = NotificationTapsLocalDataSource(
      manager: s.t.manager,
      reader: s.reader,
      context: s.clinical,
    );
    open = OpenNotificationTarget(
      NotificationTapsRepositoryImpl(source),
      s.current,
    );
  });
  tearDown(() => s.dispose());

  NotificationTarget target({String? account, String? stay}) =>
      NotificationTarget.patient(
        accountId: account ?? s.current.value.accountId,
        patientId: patient,
        admissionId: stay,
      );
  Future<bool> opens(NotificationTarget t) async =>
      (await open(t)).getOrElse(() => false);

  group('dossier visé', () {
    test('ouvre le séjour, ou le plus récent du patient', () async {
      expect(await opens(target(stay: admission)), isTrue);
      expect(s.clinical.patientId, patient);
      expect(s.clinical.admissionId, admission);
      s.clinical.admissionId = null;
      expect(await opens(target()), isTrue);
      expect(s.clinical.admissionId, admission);
    });

    test('compte différent ou séjour inconnu : rien ne s’ouvre', () async {
      expect(await opens(target(account: 'collègue')), isFalse);
      expect(await opens(target(stay: 'inconnu')), isFalse);
      expect(s.clinical.patientId, isNull);
    });

    test('service retiré ou droit perdu : rien ne s’ouvre', () async {
      CurrentAccount limited(Set<String> permissions) => CurrentAccount(
        accountId: account.accountId,
        establishmentId: account.establishmentId,
        permissions: permissions,
        wholeEstablishment: false,
        unitIds: const {},
      );
      s.current.value = limited({Permissions.patientRead});
      expect(await opens(target(stay: admission)), isFalse);
      s.current.value = limited({});
      expect((await open(target(stay: admission))).isLeft(), isTrue);
      s.current.clear();
      expect(
        (await open(
          NotificationTarget.patients(accountId: account.accountId),
        )).isLeft(),
        isTrue,
      );
      expect(s.clinical.patientId, isNull);
    });

    test('sorties du jour : la liste, sans ouvrir de dossier', () async {
      expect(
        await opens(NotificationTarget.patients(accountId: account.accountId)),
        isTrue,
      );
      expect(s.clinical.patientId, isNull);
    });
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    group('appui sur ${platform.name}', () {
      String? launch;
      setUp(() {
        launch = null;
        debugDefaultTargetPlatformOverride = platform;
        platform == TargetPlatform.android
            ? AndroidFlutterLocalNotificationsPlugin.registerWith()
            : IOSFlutterLocalNotificationsPlugin.registerWith();
        messenger.setMockMethodCallHandler(
          channel,
          (call) async => switch (call.method) {
            'initialize' || 'areNotificationsEnabled' => true,
            'checkPermissions' => {'isEnabled': true, 'isAlertEnabled': true},
            'canScheduleExactNotifications' => true,
            'pendingNotificationRequests' => <Object?>[],
            'getNotificationAppLaunchDetails' => {
              'notificationLaunchedApp': launch != null,
              if (launch != null)
                'notificationResponse': {
                  'notificationId': 1,
                  'payload': launch,
                  'notificationResponseType': 0,
                },
            },
            _ => null,
          },
        );
      });
      tearDown(() {
        debugDefaultTargetPlatformOverride = null;
        messenger.setMockMethodCallHandler(channel, null);
      });

      Future<void> tap(String payload) => messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          MethodCall('didReceiveNotificationResponse', {
            'notificationId': 1,
            'payload': payload,
            'notificationResponseType': 0,
          }),
        ),
        (_) {},
      );

      test('notification qui a lancé l’application', () async {
        launch = target(stay: admission).encode();
        expect(await source.watch().first, target(stay: admission));
      });

      test('appui reçu même après les autres adaptateurs', () async {
        final received = <NotificationTarget>[];
        final sub = source.watch().listen(received.add);
        await pumpEventQueue();
        // Chacun initialise le plugin : l'écoute doit rester en place.
        await SystemUnseenNotificationGateway(
          requestPermission: false,
        ).prepare();
        await SystemLabResultNotificationGateway(
          requestPermission: false,
        ).show(2, payload: 'x');
        await tap(target(stay: admission).encode());
        await tap('');
        await pumpEventQueue();
        expect(received, [target(stay: admission)]);
        await sub.cancel();
      });
    });
  }

  test('plateforme sans notifications : aucun appel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final sub = source.watch().listen((_) => fail('aucun appui attendu'));
    await pumpEventQueue();
    await sub.cancel();
  });
}
