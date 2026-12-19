import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lopitalo/core/notifications/local_notifications.dart';
// Adaptateur lié à la version 23.0.4, verrouillée dans pubspec.yaml.
// ignore: implementation_imports
import 'package:flutter_local_notifications/src/platform_specifics/android/method_channel_mappers.dart';

abstract class UnseenNotificationGateway {
  Future<bool> prepare();
  Future<void> schedule(
    int id,
    DateTime first,
    Duration interval, {
    required String payload,
  });
  Future<void> cancel(int id);
  Future<void> cancelPending();
}

/// Alarmes locales persistantes, sans information clinique dans leur contenu.
class SystemUnseenNotificationGateway implements UnseenNotificationGateway {
  SystemUnseenNotificationGateway({
    this.requestPermission = true,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  static const _title = 'Suivi patient à effectuer';
  static const _body =
      'Un suivi patient est attendu. Ouvrez Lopitalo pour vérifier.';
  static const _details = NotificationDetails(
    iOS: DarwinNotificationDetails(
      threadIdentifier: 'unseen_patients',
      presentAlert: true,
      presentSound: true,
    ),
  );
  static const _initialOffset = 10000000;
  Set<int>? _pending;
  bool get _ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  bool hasSchedule(int id) => _pending?.contains(id) == true;

  // La réconciliation remplace aussi les anciennes alarmes inexactes et
  // celles annulées par Android après un changement d'autorisation. « v2 » :
  // les rappels portent le patient à ouvrir, ceux d'avant sont recréés.
  String get scheduleRevision => _ios ? 'ios_v2' : '${_androidMode.name}_v2';
  AndroidScheduleMode _androidMode = AndroidScheduleMode.inexactAllowWhileIdle;

  final bool requestPermission;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _asked = false;
  bool _askedExact = false;
  static const channel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  static const firstId = 30000000;
  static const lastId = 39999999;
  bool get _supported =>
      _ios || (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  @override
  Future<bool> prepare() async {
    if (!_supported) return false;
    if (!_ready) {
      await LocalNotifications.initialize(_plugin);
      _ready = true;
    }
    if (_ios) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()!;
      if (requestPermission && !_asked) {
        _asked = true;
        await ios.requestPermissions(alert: true, sound: true, badge: false);
      }
      final allowed = (await ios.checkPermissions())?.isAlertEnabled ?? false;
      if (allowed) {
        _pending = {
          for (final item in await _plugin.pendingNotificationRequests())
            item.id,
        };
      }
      return allowed;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()!;
    if (requestPermission && !_asked) {
      _asked = true;
      await android.requestNotificationsPermission();
    }
    if (!(await android.areNotificationsEnabled() ?? false)) return false;
    var exact = await android.canScheduleExactNotifications() ?? false;
    if (!exact && requestPermission && !_askedExact) {
      _askedExact = true;
      exact = await android.requestExactAlarmsPermission() ?? false;
    }
    _androidMode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    _pending = {
      for (final item in await _plugin.pendingNotificationRequests()) item.id,
    };
    return true;
  }

  @override
  Future<void> schedule(
    int id,
    DateTime first,
    Duration interval, {
    required String payload,
  }) async {
    if (!_supported) return;
    if (interval < const Duration(minutes: 1)) {
      throw ArgumentError.value(interval, 'interval');
    }
    if (_ios) {
      await _scheduleIos(id, first, interval, payload);
      return;
    }
    // L'API publique fixe calledAt à maintenant. Le protocole Android permet
    // de l'ancrer sur l'échéance clinique, sans repousser l'alarme à chaque
    // ouverture. Le receiver du plugin répète et restaure après redémarrage.
    await channel.invokeMethod<void>('periodicallyShowWithDuration', {
      'id': id,
      'title': _title,
      'body': _body,
      'calledAt': first.millisecondsSinceEpoch,
      'repeatIntervalMilliseconds': interval.inMilliseconds,
      'payload': payload,
      'platformSpecifics': {
        ...const AndroidNotificationDetails(
          'unseen_patients_v1',
          'Suivi des patients',
          channelDescription: 'Rappels selon la priorité actuelle du patient',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.private,
        ).toMap(),
        'scheduleMode': _androidMode.name,
      },
    });
    _pending?.add(id);
  }

  Future<void> _scheduleIos(
    int id,
    DateTime first,
    Duration interval,
    String payload,
  ) async {
    // iOS compte aussi les notifications de sortie dans la limite de 64.
    final pending = _pending!;
    final remaining = first.difference(_now());
    final initial = id + _initialOffset;
    final early = remaining + const Duration(seconds: 5) < interval;
    final immediate = remaining <= const Duration(seconds: 2);
    final slots =
        (pending.contains(id) ? 0 : 1) +
        (early && !immediate && !pending.contains(initial) ? 1 : 0);
    if (pending.length + slots > 64) {
      throw StateError('Limite de notifications iOS atteinte.');
    }
    // Le déclencheur répétitif iOS démarre à la programmation. Si le
    // suivi a été reçu en retard, conserver aussi la première échéance.
    await _plugin.periodicallyShowWithDuration(
      id: id,
      title: _title,
      body: _body,
      payload: payload,
      repeatDurationInterval: interval,
      notificationDetails: _details,
    );
    pending.add(id);
    try {
      if (early && immediate) {
        await _plugin.show(
          id: initial,
          title: _title,
          body: _body,
          payload: payload,
          notificationDetails: _details,
        );
      } else if (early) {
        await _plugin.zonedSchedule(
          id: initial,
          title: _title,
          body: _body,
          payload: payload,
          scheduledDate: tz.TZDateTime.from(first, tz.UTC),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: _details,
        );
        pending.add(initial);
      }
    } catch (_) {
      await cancel(id);
      rethrow;
    }
  }

  @override
  Future<void> cancel(int id) async {
    if (!_supported) return;
    await _plugin.cancel(id: id);
    _pending?.remove(id);
    if (_ios) {
      await _plugin.cancel(id: id + _initialOffset);
      _pending
        ?..remove(id)
        ..remove(id + _initialOffset);
    }
  }

  @override
  Future<void> cancelPending() async {
    if (!_supported) return;
    for (final row in await _plugin.pendingNotificationRequests()) {
      final upper = _ios ? lastId + _initialOffset : lastId;
      if (row.id >= firstId && row.id <= upper) {
        await _plugin.cancel(id: row.id);
        _pending?.remove(row.id);
      }
    }
  }
}
