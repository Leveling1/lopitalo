import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_motion.dart';

/// Changements de page de Lopitalo, à utiliser dans le routeur.
///
/// - [fade] : écran racine (après le démarrage, entre onglets) : la
///   nouvelle page apparaît en fondu par-dessus l'ancienne, qui reste
///   opaque dessous jusqu'à la fin (jamais deux pages transparentes) ;
/// - [push] : écran secondaire qui glisse depuis la droite (fiche, détail) ;
/// - [modal] : écran de saisie qui monte du bas (admission, relevé).
///
/// Les pages restent opaques pendant le glissement : on ne voit jamais deux
/// pages l'une à travers l'autre.
///
/// Sans animation si le téléphone demande de réduire les animations.
abstract final class AppPageTransitions {
  static CustomTransitionPage<void> fade(GoRouterState state, Widget child) =>
      _page(state, child, (animation, child) {
        return FadeTransition(
          opacity: _EnterOnly(
            CurvedAnimation(parent: animation, curve: AppMotion.standardCurve),
          ),
          child: child,
        );
      });

  static CustomTransitionPage<void> push(GoRouterState state, Widget child) =>
      _page(state, child, (animation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.emphasized,
        );
        return SlideTransition(
          position: Tween(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      });

  static CustomTransitionPage<void> modal(GoRouterState state, Widget child) =>
      _page(state, child, (animation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.emphasized,
        );
        return SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      });

  static CustomTransitionPage<void> _page(
    GoRouterState state,
    Widget child,
    Widget Function(Animation<double> animation, Widget child) transition,
  ) {
    return AppTransitionPage(
      key: state.pageKey,
      uri: state.uri,
      extra: state.extra,
      child: child,
      transitionDuration: AppMotion.page,
      reverseTransitionDuration: AppMotion.page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          AppMotion.reduced(context) ? child : transition(animation, child),
    );
  }
}

/// Page de Lopitalo : garde son adresse et ses données, lues par
/// `context.pageUri` et `context.pageExtra` (`core/routes/page_location.dart`).
class AppTransitionPage extends CustomTransitionPage<void> {
  const AppTransitionPage({
    required super.key,
    required this.uri,
    required this.extra,
    required super.child,
    required super.transitionsBuilder,
    super.transitionDuration,
    super.reverseTransitionDuration,
  });

  /// Adresse de la page (chemin et paramètres).
  final Uri uri;

  /// Données passées à la navigation (`extra` de go_router).
  final Object? extra;
}

/// Opacité d'une page qui entre ; une page qui sort reste opaque (elle est
/// sous la nouvelle page, qui la recouvre en fondu).
class _EnterOnly extends Animation<double>
    with AnimationWithParentMixin<double> {
  _EnterOnly(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value =>
      parent.status == AnimationStatus.reverse ? 1 : parent.value;
}
