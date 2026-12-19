import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Point d'entrée unique du plugin de notifications, sur Android et iOS.
///
/// Chaque `initialize` remplace l'écoute de l'appui par la sienne : tous les
/// adaptateurs passent donc par ici, sinon un appui serait perdu.
abstract final class LocalNotifications {
  static const _settings = InitializationSettings(
    android: AndroidInitializationSettings('ic_stat_lopitalo'),
    iOS: DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    ),
  );

  static final _taps = StreamController<String>.broadcast();

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Contenu technique des notifications touchées, application déjà lancée.
  static Stream<String> get taps => _taps.stream;

  static Future<void> initialize(FlutterLocalNotificationsPlugin plugin) =>
      plugin.initialize(
        settings: _settings,
        onDidReceiveNotificationResponse: _received,
      );

  /// Contenu de la notification qui a lancé l'application, s'il y en a une.
  ///
  /// À lire après [initialize] : iOS livre à [taps] tout appui reçu ensuite.
  static Future<String?> launchPayload(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    final details = await plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }

  static void _received(NotificationResponse response) =>
      _taps.add(response.payload ?? '');
}
