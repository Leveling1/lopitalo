import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import '../../domain/usecases/reconcile_unseen_notifications.dart';

/// Toujours actif après le démarrage, même sans ouvrir l'écran Alertes.
class UnseenNotificationsCubit extends Cubit<Failure?> {
  UnseenNotificationsCubit(
    this._reconcile,
    WatchClinicalChanges watch, {
    Duration refreshEvery = const Duration(minutes: 1),
  }) : super(null) {
    _changes = watch({
      ClinicalChange.session,
      ClinicalChange.data,
      ClinicalChange.access,
    }).listen((_) => refresh());
    _timer = Timer.periodic(refreshEvery, (_) => refresh());
    unawaited(refresh());
  }

  final ReconcileUnseenNotifications _reconcile;
  StreamSubscription<ClinicalChange>? _changes;
  Timer? _timer;
  bool _running = false;
  bool _again = false;

  Future<void> refresh() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        final result = await _reconcile(NoParams());
        if (!isClosed) emit(result.fold((failure) => failure, (_) => null));
      } while (_again && !isClosed);
    } finally {
      _running = false;
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _changes?.cancel();
    return super.close();
  }
}
