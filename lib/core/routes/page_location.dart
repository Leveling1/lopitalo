import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../animations/page/app_page_transitions.dart';

/// Adresse et données de la page qui contient ce contexte.
///
/// À utiliser à la place de `GoRouterState.of(context)` : pendant la
/// fermeture d'une page (croix, flèche, retour d'Android), go_router peut ne
/// plus la trouver dans son registre et `GoRouterState.of` tourne alors sans
/// fin, ce qui bloque l'application. Ici, l'adresse est lue dans la page
/// elle-même ([AppTransitionPage]), toujours présente.
extension PageLocation on BuildContext {
  /// Adresse de la page (chemin et paramètres).
  Uri get pageUri {
    final settings = ModalRoute.settingsOf(this);
    if (settings is AppTransitionPage) return settings.uri;
    // Page créée hors de AppPageTransitions (tests, écrans de démarrage).
    return GoRouterState.of(this).uri;
  }

  /// Données passées à la navigation (`extra` de go_router).
  Object? get pageExtra {
    final settings = ModalRoute.settingsOf(this);
    if (settings is AppTransitionPage) return settings.extra;
    return GoRouterState.of(this).extra;
  }
}
