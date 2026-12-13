import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

abstract class LabResultNotificationGateway {
  Future<void> show(int id);
}

/// Notification générique : aucun nom ni résultat clinique sur l'écran verrouillé.
class SystemLabResultNotificationGateway
    implements LabResultNotificationGateway {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  @override
  Future<void> show(int id) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    if (!_ready) {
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
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
      await ios?.requestPermissions(alert: true, sound: true, badge: false);
      _ready = true;
    }
    await _plugin.show(
      id: id,
      title: 'Résultat d’examen disponible',
      body:
          'Une réponse à votre demande est disponible. Ouvrez Lopitalo pour la consulter.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'lab_results_v1',
          'Résultats d’examens',
          channelDescription: 'Réponses à vos demandes d’examens',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.private,
        ),
        iOS: DarwinNotificationDetails(threadIdentifier: 'lab_results'),
      ),
    );
  }
}
