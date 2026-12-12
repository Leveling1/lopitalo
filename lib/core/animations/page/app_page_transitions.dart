import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_motion.dart';

/// Changements de page de Lopitalo, à utiliser dans le routeur.
///
/// - [fade] : écran racine (après le démarrage, entre onglets) : la
///   nouvelle page apparaît en fondu par-dessus l'ancienne, qui reste
///   opaque dessous jusqu'à la fin (jamais deux pages transparentes) ;
/// - [push] : écran secondaire qui arrive de la droite (fiche, détail) ;
/// - [modal] : écran de saisie qui monte du bas (admission, relevé).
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
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      });

  static CustomTransitionPage<void> modal(GoRouterState state, Widget child) =>
      _page(state, child, (animation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.emphasized,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      });

  static CustomTransitionPage<void> _page(
    GoRouterState state,
    Widget child,
    Widget Function(Animation<double> animation, Widget child) transition,
  ) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: AppMotion.page,
      reverseTransitionDuration: AppMotion.page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          AppMotion.reduced(context) ? child : transition(animation, child),
    );
  }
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
