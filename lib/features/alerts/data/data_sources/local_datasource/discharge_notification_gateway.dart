import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Adaptateur système remplaçable dans les tests, sans contenu clinique.
abstract class DischargeNotificationGateway {
  Future<bool> prepare();
  Future<void> show(int id, int count);
  Future<void> schedule(int id, int count, tz.TZDateTime at);
  Future<void> cancel(int id);
  Future<void> cancelPending();
}

class SystemDischargeNotificationGateway
    implements DischargeNotificationGateway {
  SystemDischargeNotificationGateway()
    : _plugin = FlutterLocalNotificationsPlugin();
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _asked = false;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'discharge_daily_v1',
      'Sorties prévues',
      channelDescription: 'Rappels des sorties prévues aujourd’hui',
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.private,
    ),
    iOS: DarwinNotificationDetails(threadIdentifier: 'discharge_daily'),
  );

  @override
  Future<bool> prepare() async {
    if (!_supported) return false;
    if (!_initialized) {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_lopitalo'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _initialized = true;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (!_asked) {
      _asked = true;
      if (android != null) await android.requestNotificationsPermission();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              sound: true,
              badge: false,
            ) ??
            false;
      }
    }
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final permissions = await ios?.checkPermissions();
    return permissions?.isAlertEnabled ?? false;
  }

  static String _body(int count) => count == 1
      ? '1 patient a une sortie prévue aujourd’hui. Ouvrez Lopitalo pour vérifier.'
      : '$count patients ont une sortie prévue aujourd’hui. Ouvrez Lopitalo pour vérifier.';

  @override
  Future<void> show(int id, int count) => _plugin.show(
    id: id,
    title: 'Sorties prévues aujourd’hui',
    body: _body(count),
    notificationDetails: _details,
  );

  @override
  Future<void> schedule(
    int id,
    int count,
    tz.TZDateTime at,
  ) => _plugin.zonedSchedule(
    id: id,
    title: 'Sorties prévues aujourd’hui',
    body: _body(count),
    scheduledDate: at,
    notificationDetails: _details,
    // Une sortie est un rappel de journée : aucune permission d'alarme exacte.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );

  @override
  Future<void> cancel(int id) async {
    if (_supported) await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelPending() async {
    if (!_supported) return;
    for (final notice in await _plugin.pendingNotificationRequests()) {
      // Plage réservée aux clés calendaires de ces rappels.
      if (notice.id >= 20000101 && notice.id <= 29991231) {
        await _plugin.cancel(id: notice.id);
      }
    }
  }
}
