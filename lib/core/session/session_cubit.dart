import 'dart:async';
import '../clinical/clinical_context.dart';
import '../errors/app_failures.dart';
import '../errors/failure.dart';
import '../usecases/usecase.dart';
import '../usecases/watch_clinical_changes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'session.dart';
import 'session_gate.dart';

/// Session ouverte, partagée par toute l'application.
///
/// `null` tant que personne n'est connecté. La feature `auth` l'ouvre après la
/// connexion ; « Verrouiller » et « Déconnexion » la ferment.
class SessionCubit extends Cubit<Session?> {
  SessionCubit(
    this._gate, {
    UseCase<Session, NoParams>? refresh,
    WatchClinicalChanges? watch,
  }) : _refresh = refresh,
       super(null) {
    _changes = watch
        ?.call({ClinicalChange.access})
        .listen((_) => unawaited(refreshSession()));
  }

  final UseCase<Session, NoParams>? _refresh;
  StreamSubscription<ClinicalChange>? _changes;
  bool _refreshing = false;
  bool _refreshAgain = false;

  Future<void> refreshSession() async {
    if (state == null || _refresh == null || isClosed) return;
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    try {
      do {
        _refreshAgain = false;
        final original = state;
        final result = await _refresh(NoParams());
        if (isClosed || !identical(state, original)) return;
        await result.fold(
          (failure) async {
            // Une erreur temporaire de lecture ne ferme pas la session locale.
            if (failure is AccessRevokedFailure ||
                failure is DeviceWipedFailure ||
                failure is AuthorizationFailure) {
              await signOut();
            }
          },
          (session) async {
            // Actualiser les droits ne constitue pas une nouvelle connexion :
            // les écrans conservent leur état en cours (notamment le code QR).
            emit(session);
          },
        );
      } while (_refreshAgain && state != null && !isClosed);
    } finally {
      _refreshing = false;
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }

  final SessionGate _gate;

  void open(Session session) {
    emit(session);
    _gate.opened();
  }

  /// Change le service affiché.
  void selectService(String service) {
    final current = state;
    if (current == null) return;
    emit(current.withService(service));
    _gate.selectService(service);
  }

  /// Reflète le service déjà choisi par identifiant dans le contexte clinique.
  /// Ne relance pas une sélection par libellé (deux services peuvent avoir le même nom).
  void reflectService(String service) {
    final current = state;
    if (current != null) emit(current.withService(service));
  }

  /// Verrouille la session (le verrou du téléphone la rouvrira).
  Future<void> lock() async {
    await _gate.lock();
    emit(null);
  }

  Future<void> signOut() async {
    await _gate.signOut();
    emit(null);
  }

  Future<void> paused() async {
    if (state != null) await _gate.paused();
  }

  /// Renvoie `true` si la session vient d'être verrouillée.
  Future<bool> resumed() async {
    if (state == null) return false;
    final locked = await _gate.resumed();
    if (locked) emit(null);
    if (!locked) await refreshSession();
    return locked || state == null;
  }
}
