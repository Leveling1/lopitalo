import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typographie de Lopitalo.
///
/// Une seule famille pour tout le texte : Atkinson Hyperlegible Next, dessinée
/// par le Braille Institute pour que chaque caractère se distingue (1, l, I ;
/// 0, O). Les constantes vitales et les doses utilisent sa version Mono, dont
/// les chiffres ont tous la même largeur.
///
/// Graisses incluses : 400 (texte), 700 (libellés, boutons), 800 (titres) ;
/// Mono : 400 et 700. Une autre graisse serait simulée par le moteur (rendu
/// dégradé) : ajouter son fichier dans pubspec.yaml avant de l'utiliser.
/// Pas de graisse fine, pas d'italique ni de majuscules pour le texte courant.
class AppFonts {
  AppFonts._();

  /// Familles déclarées dans pubspec.yaml (fichiers dans assets/fonts/).
  static const String family = 'Atkinson Hyperlegible Next';
  static const String monoFamily = 'Atkinson Hyperlegible Mono';

  static const FontWeight regular = FontWeight.w400;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight extraBold = FontWeight.w800;

  /// Échelle typographique (tailles en px logiques / hauteur de ligne).
  static TextTheme textTheme() {
    TextStyle s(double size, double height, FontWeight weight) =>
        TextStyle(
          fontFamily: family,
          fontSize: size,
          height: height,
          fontWeight: weight,
          color: AppColors.navy,
        );

    return TextTheme(
      displaySmall: s(42, 1.1, extraBold),
      headlineMedium: s(30, 1.2, extraBold),
      headlineSmall: s(24, 1.25, extraBold),
      titleLarge: s(21, 1.3, extraBold),
      titleMedium: s(17, 1.4, bold),
      titleSmall: s(16, 1.4, bold),
      bodyLarge: s(17, 1.55, regular),
      bodyMedium: s(16, 1.5, regular),
      bodySmall: s(15, 1.45, regular),
      labelLarge: s(17, 1.2, bold),
      labelMedium: s(15, 1.3, bold),
      labelSmall: s(14, 1.3, bold),
    );
  }

  /// Constantes vitales, doses, numéros : chiffres à chasse fixe.
  static TextStyle vitals({double fontSize = 17, FontWeight weight = bold}) =>
      TextStyle(
        fontFamily: monoFamily,
        fontSize: fontSize,
        fontWeight: weight,
        height: 1.3,
        color: AppColors.navy,
      );
}
