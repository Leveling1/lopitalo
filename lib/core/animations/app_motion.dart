import 'package:flutter/widgets.dart';

import '../themes/app_diemens.dart';

/// Durées et courbes des animations de Lopitalo.
///
/// Toutes les animations respectent le réglage du téléphone « réduire les
/// animations » : voir [AppMotion.reduced].
abstract final class AppMotion {
  /// Appui sur un bouton, une carte, une ligne.
  static const Duration press = Duration(milliseconds: 120);

  /// Changement d'état d'un composant (onglet, interrupteur, case).
  static const Duration standard = Duration(milliseconds: 200);

  /// Changement de page.
  static const Duration page = Duration(milliseconds: 300);

  /// Ouverture d'une feuille du bas.
  static const Duration sheet = Duration(milliseconds: 280);

  /// Apparition d'un élément au défilement.
  static const Duration reveal = Duration(milliseconds: 360);

  /// Décalage entre deux éléments d'une liste qui apparaissent.
  static const Duration stagger = Duration(milliseconds: 40);

  /// Décalage maximal (au-delà, les éléments apparaissent ensemble).
  static const int staggerMaxItems = 8;

  /// Cycle des illustrations animées (onboarding).
  static const Duration loop = Duration(seconds: 6);

  /// Pulsation d'une alarme.
  static const Duration alarmPulse = Duration(milliseconds: 1600);

  /// Ondes autour de la cloche.
  static const Duration ripple = Duration(milliseconds: 2400);

  static const Curve emphasized = Cubic(0.2, 0.7, 0.2, 1);
  static const Curve overshoot = Cubic(0.3, 1.4, 0.5, 1);
  static const Curve exit = Curves.easeInCubic;
  static const Curve standardCurve = Curves.easeOutCubic;

  /// Échelle d'un élément appuyé.
  static const double pressedScale = 0.98;

  /// Vitesse minimale (px/s) d'un geste horizontal pour changer de page.
  static const double swipeVelocity = 200;

  /// Distance parcourue par un élément qui apparaît (px logiques).
  static const double revealOffset = AppDimens.space12;

  /// Vrai si le téléphone demande de réduire les animations.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
