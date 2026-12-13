import 'package:flutter_bloc/flutter_bloc.dart';

import 'session.dart';
import 'session_gate.dart';

/// Session ouverte, partagée par toute l'application.
///
/// `null` tant que personne n'est connecté. La feature `auth` l'ouvre après la
/// connexion ; « Verrouiller » et « Déconnexion » la ferment.
class SessionCubit extends Cubit<Session?> {
  SessionCubit(this._gate) : super(null);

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
    return locked;
  }
}
