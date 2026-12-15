import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/firebase_options.dart';
import '../../domain/usecases/run_backend_sync.dart';
import 'backend_sync_worker.dart';

bool isSyncSignal(Map<String, dynamic> data) =>
    data.length == 1 && data['kind'] == 'sync_v1';

@pragma('vm:entry-point')
Future<void> receivePush(RemoteMessage message) async {
  if (!isSyncSignal(message.data)) return;
  WidgetsFlutterBinding.ensureInitialized();
  await runBackendWorker(fromPush: true);
}

/// L’identifiant Firebase ne passe ni dans les opérations partagées ni dans les journaux.
class PushNotifications with WidgetsBindingObserver {
  PushNotifications(this.manager, this.clinical);
  final DatabaseManager manager;
  final ClinicalContext clinical;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  FirebaseMessaging? _messaging;
  RunBackendSync? _sync;
  String? _fid;
  bool? _allowed;
  bool _asked = false;
  bool _refreshing = false;
  bool _disposed = false;
  Timer? _retry;

  Future<void> start(RunBackendSync sync) async {
    if (kIsWeb ||
        !{
          TargetPlatform.android,
          TargetPlatform.iOS,
        }.contains(defaultTargetPlatform)) {
      return;
    }
    _sync = sync;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      if (_disposed) return;
      FirebaseMessaging.onBackgroundMessage(receivePush);
      _messaging = FirebaseMessaging.instance;
      WidgetsBinding.instance.addObserver(this);
      _subscriptions.addAll([
        clinical.changes
            .where((change) => change == ClinicalChange.session)
            .listen((_) => unawaited(_refresh())),
        _messaging!.onRegistered.listen((fid) {
          if (fid.isEmpty || _fid == fid) return;
          _fid = fid;
          if (_allowed == true) unawaited(_wake());
        }, onError: (Object _) => _scheduleRetry()),
        _messaging!.onUnregistered.listen((fid) {
          if (_fid != fid) return;
          _fid = null;
          _allowed = false;
          unawaited(_wake());
          _scheduleRetry();
        }, onError: (Object _) {}),
        FirebaseMessaging.onMessage.listen(_receive),
        FirebaseMessaging.onMessageOpenedApp.listen(_receive),
      ]);
      unawaited(_refresh());
      final initial = await _messaging!.getInitialMessage();
      if (initial != null) _receive(initial);
    } catch (_) {
      // Le démarrage et la synchronisation hors ligne restent indépendants de Firebase.
    }
  }

  void _receive(RemoteMessage message) {
    if (isSyncSignal(message.data)) unawaited(_wake());
  }

  Future<void> _wake() async {
    if (_disposed || !manager.isOpen) return;
    await _sync?.call(NoParams());
    if (!_disposed) clinical.notify(ClinicalChange.data);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final messaging = _messaging;
    if (_disposed || _refreshing || messaging == null || !manager.isOpen) {
      return;
    }
    _refreshing = true;
    _retry?.cancel();
    try {
      final db = manager.db;
      final session = await db.select(db.localSession).getSingleOrNull();
      if (session?.accountId == null || session?.unlockedUntil == null) {
        _allowed = null;
        if (session != null && session.accountId == null && _fid != null) {
          await messaging.unregister().timeout(const Duration(seconds: 12));
        }
        return;
      }
      var settings = await messaging.getNotificationSettings();
      if (!_asked &&
          settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        _asked = true;
        settings = await messaging.requestPermission(badge: false);
      }
      _allowed =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (_allowed != true) {
        await _wake();
        return;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          await messaging.getAPNSToken() == null) {
        _scheduleRetry();
        return;
      }
      final previous = _fid;
      await messaging.register().timeout(const Duration(seconds: 12));
      if (_fid == null) {
        _scheduleRetry();
      } else if (previous == _fid) {
        await _wake();
      }
    } catch (_) {
      _scheduleRetry();
    } finally {
      _refreshing = false;
    }
  }

  void _scheduleRetry() {
    if (!_disposed) {
      _retry = Timer(const Duration(minutes: 1), () => unawaited(_refresh()));
    }
  }

  /// Champ absent si Firebase n'est pas prêt, chaîne vide pour dissocier.
  Future<String?> registration(String deviceId, String accountId) async {
    if (!manager.isOpen) return null;
    final db = manager.db;
    final session = await db.select(db.localSession).getSingleOrNull();
    if (session == null || session.deviceId != deviceId) return null;
    if (session.accountId != accountId || _allowed == false) return '';
    if (session.unlockedUntil == null || _allowed != true) return null;
    return _fid;
  }

  Future<void> dispose() async {
    _disposed = true;
    _retry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
  }
}
