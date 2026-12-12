import 'package:flutter_bloc/flutter_bloc.dart';

import 'session.dart';

/// Session ouverte, partagée par toute l'application.
///
/// `null` tant que personne n'est connecté. La feature `auth` l'ouvre après la
/// connexion ; le bouton « Déconnexion » la ferme ([signOut]).
class SessionCubit extends Cubit<Session?> {
  SessionCubit() : super(null);

  void open(Session session) => emit(session);

  /// Change le service affiché.
  void selectService(String service) {
    final current = state;
    if (current != null) emit(current.withService(service));
  }

  void signOut() => emit(null);
}
