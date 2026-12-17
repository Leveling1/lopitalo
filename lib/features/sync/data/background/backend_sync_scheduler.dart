import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../../domain/entities/backend_sync.dart';
import '../../domain/usecases/run_backend_sync.dart';
import 'backend_sync_worker.dart';

/// Le journal SQLite déclenche le travail ; aucun écran ne dépend du réseau.
class BackendSyncScheduler with WidgetsBindingObserver {
  BackendSyncScheduler(this.run, this.manager, this.context, this.clinical);
  final RunBackendSync run;
  final DatabaseManager manager;
  final DeviceContextHolder context;
  final ClinicalContext clinical;
  StreamSubscription<ClinicalChange>? _session;
  StreamSubscription<Object?>? _writes;
  AppDatabase? _observed;
  Timer? _poll;
  Timer? _debounce;
  bool _busy = false;
  bool _stopped = true;
  bool _native = false;
  int _failures = 0;
  DateTime _next = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> start() async {
    if (!_stopped) return;
    _stopped = false;
    WidgetsBinding.instance.addObserver(this);
    _session = clinical.changes
        .where((e) => e == ClinicalChange.session)
        .listen((_) {
          _next = DateTime.fromMillisecondsSinceEpoch(0);
          unawaited(_tick());
        });
    _poll = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_tick()),
    );
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      try {
        // Le travail de fond tourne dans un autre moteur, avec son propre
        // accès au stockage sécurisé. Attendre une première lecture ici évite
        // que les deux créent chacun leur clé au tout premier lancement : celle
        // de la base deviendrait illisible, et la session serait perdue.
        await manager.exists();
        await Workmanager().initialize(backendSyncDispatcher);
        await Workmanager().registerPeriodicTask(
          backendSyncTask,
          backendSyncTask,
          frequency: const Duration(minutes: 15),
          constraints: Constraints(networkType: NetworkType.connected),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
          backoffPolicy: BackoffPolicy.exponential,
          backoffPolicyDelay: const Duration(seconds: 30),
        );
        _native = true;
      } catch (_) {
        // La boucle locale reste active si l'ordonnanceur n'est pas disponible.
      }
    }
    await _tick();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_stopped) return;
    if (state == AppLifecycleState.resumed) {
      // Le worker utilise un autre isolate. Ses écritures SQLite ne réveillent
      // pas les écrans, même si le curseur serveur est déjà à jour.
      if (manager.isOpen &&
          context.hasValue &&
          context.value.accountId != null) {
        clinical.notify(ClinicalChange.data);
      }
      _next = DateTime.fromMillisecondsSinceEpoch(0);
      unawaited(_tick());
    } else if (state == AppLifecycleState.paused) {
      unawaited(_enqueue());
    }
  }

  Future<void> _enqueue() async {
    if (!_native || _stopped) return;
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await Workmanager().registerProcessingTask(
          '$backendSyncTask.pending',
          '$backendSyncTask.pending',
          constraints: Constraints(networkType: NetworkType.connected),
        );
        return;
      }
      await Workmanager().registerOneOffTask(
        '$backendSyncTask.pending',
        backendSyncTask,
        existingWorkPolicy: ExistingWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.connected),
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(seconds: 30),
      );
    } catch (_) {
      // Le journal durable sera repris par le travail périodique.
    }
  }

  Future<void> _tick() async {
    try {
      await _attempt();
    } catch (_) {
      // Une fermeture ou un effacement peut intervenir pendant l'abonnement.
      // La boucle reprend sur la base suivante, sans recréer celle effacée.
      _next = DateTime.now().add(const Duration(seconds: 30));
    }
  }

  Future<void> _attempt() async {
    if (_stopped || !manager.isOpen || !context.hasValue) return;
    if (!identical(_observed, manager.db)) {
      await _writes?.cancel();
      _observed = manager.db;
      _writes = manager.db
          .customSelect('SELECT COUNT(*) FROM ops', readsFrom: {manager.db.ops})
          .watch()
          .listen((_) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 500), () {
              if (_failures == 0 && !_busy) {
                _next = DateTime.fromMillisecondsSinceEpoch(0);
              }
              unawaited(_enqueue());
              unawaited(_tick());
            });
          }, onError: (Object _) {});
    }
    if (_busy || DateTime.now().isBefore(_next)) return;
    _busy = true;
    try {
      final result = await run(NoParams());
      result.fold(
        (failure) {
          // Le serveur est joignable : les nouvelles saisies partent aussitôt.
          if (failure is PartialSyncFailure) {
            _failures = 0;
            _next = DateTime.now().add(const Duration(seconds: 30));
            return;
          }
          _failures = (_failures + 1).clamp(1, 6);
          // Réseau absent : une minute au plus entre deux essais. Dans un
          // hôpital, la connexion peut ne revenir que quelques instants.
          final seconds = failure is ConnectionFailure
              ? math.min(5 * (1 << _failures), 60)
              : 300;
          _next = DateTime.now().add(Duration(seconds: seconds));
        },
        (value) {
          _failures = 0;
          _next = DateTime.now().add(Duration(seconds: value.hasMore ? 1 : 30));
          if (value.hasMore) unawaited(_enqueue());
        },
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> stop() async {
    _stopped = true;
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _debounce?.cancel();
    await _writes?.cancel();
    await _session?.cancel();
    _observed = null;
  }
}
