import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

abstract class LabResultNotificationGateway {
  Future<bool> show(int id);
}

/// Notification générique : aucun nom ni résultat clinique sur l'écran verrouillé.
class SystemLabResultNotificationGateway
    implements LabResultNotificationGateway {
  SystemLabResultNotificationGateway({this.requestPermission = true});
  final bool requestPermission;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _asked = false;

  @override
  Future<bool> show(int id) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return false;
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
      _ready = true;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (requestPermission && !_asked) {
      await android?.requestNotificationsPermission();
      await ios?.requestPermissions(alert: true, sound: true, badge: false);
      _asked = true;
    }
    // Un refus ne doit pas devenir un accusé définitif dans la base locale.
    // Relire l'autorisation permet de reprendre après activation dans Android.
    final allowed = android != null
        ? await android.areNotificationsEnabled() ?? false
        : (await ios?.checkPermissions())?.isAlertEnabled ?? false;
    if (!allowed) return false;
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
          onlyAlertOnce: true,
          visibility: NotificationVisibility.private,
        ),
        iOS: DarwinNotificationDetails(threadIdentifier: 'lab_results'),
      ),
    );
    return true;
  }
}
