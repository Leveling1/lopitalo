import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// Adaptateur lié à la version 23.0.4, verrouillée dans pubspec.yaml.
// ignore: implementation_imports
import 'package:flutter_local_notifications/src/platform_specifics/android/method_channel_mappers.dart';

abstract class UnseenNotificationGateway {
  Future<bool> prepare();
  Future<void> schedule(int id, DateTime first, Duration interval);
  Future<void> cancel(int id);
  Future<void> cancelPending();
}

/// Alarmes Android persistantes, sans information clinique dans leur contenu.
class SystemUnseenNotificationGateway implements UnseenNotificationGateway {
  SystemUnseenNotificationGateway({this.requestPermission = true});

  final bool requestPermission;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _asked = false;
  static const channel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  static const firstId = 30000000;
  static const lastId = 39999999;
  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> prepare() async {
    if (!_supported) return false;
    if (!_ready) {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_lopitalo'),
        ),
      );
      _ready = true;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()!;
    if (requestPermission && !_asked) {
      _asked = true;
      await android.requestNotificationsPermission();
    }
    return await android.areNotificationsEnabled() ?? false;
  }

  @override
  Future<void> schedule(int id, DateTime first, Duration interval) async {
    if (!_supported) return;
    if (interval < const Duration(minutes: 1)) {
      throw ArgumentError.value(interval, 'interval');
    }
    // L'API publique fixe calledAt à maintenant. Le protocole Android permet
    // de l'ancrer sur l'échéance clinique, sans repousser l'alarme à chaque
    // ouverture. Le receiver du plugin répète et restaure après redémarrage.
    await channel.invokeMethod<void>('periodicallyShowWithDuration', {
      'id': id,
      'title': 'Suivi patient à effectuer',
      'body': 'Un suivi patient est attendu. Ouvrez Lopitalo pour vérifier.',
      'calledAt': first.millisecondsSinceEpoch,
      'repeatIntervalMilliseconds': interval.inMilliseconds,
      'payload': '',
      'platformSpecifics': {
        ...const AndroidNotificationDetails(
          'unseen_patients_v1',
          'Suivi des patients',
          channelDescription: 'Rappels selon la priorité actuelle du patient',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.private,
        ).toMap(),
        'scheduleMode': AndroidScheduleMode.inexactAllowWhileIdle.name,
      },
    });
  }

  @override
  Future<void> cancel(int id) async {
    if (_supported) await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelPending() async {
    if (!_supported) return;
    for (final row in await _plugin.pendingNotificationRequests()) {
      if (row.id >= firstId && row.id <= lastId) await cancel(row.id);
    }
  }
}
