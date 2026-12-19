import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/notification_target.dart';
import '../../domain/usecases/notification_taps.dart';

class NotificationTapsState extends Equatable {
  const NotificationTapsState({this.pending, this.ready});

  /// Notification touchée, en attente d'une session ouverte.
  final NotificationTarget? pending;

  /// Écran à afficher : son dossier est ouvert.
  final NotificationTargetKind? ready;

  @override
  List<Object?> get props => [pending, ready];
}

/// Retient la notification touchée jusqu'à ce que l'application puisse
/// l'ouvrir (démarrage, connexion).
class NotificationTapsCubit extends Cubit<NotificationTapsState> {
  NotificationTapsCubit(WatchNotificationTaps watch, this._open)
    : super(const NotificationTapsState()) {
    _taps = watch().listen((t) => emit(NotificationTapsState(pending: t)));
  }

  final OpenNotificationTarget _open;
  late final StreamSubscription<NotificationTarget> _taps;

  /// L'accueil est affiché, session ouverte : le dossier peut s'ouvrir.
  Future<void> open() async {
    final target = state.pending;
    if (target == null) return;
    emit(const NotificationTapsState());
    final result = await _open(target);
    // Une autre notification touchée entre-temps passe devant.
    if (isClosed || state.pending != null) return;
    if (result.getOrElse(() => false)) {
      emit(NotificationTapsState(ready: target.kind));
    }
  }

  void shown() => emit(NotificationTapsState(pending: state.pending));

  @override
  Future<void> close() async {
    await _taps.cancel();
    return super.close();
  }
}
