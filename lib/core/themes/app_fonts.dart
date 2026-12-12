import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typographie de Lopitalo.
///
/// Une seule famille pour tout le texte : Atkinson Hyperlegible Next, dessinée
/// par le Braille Institute pour que chaque caractère se distingue (1, l, I ;
/// 0, O). Les constantes vitales et les doses utilisent sa version Mono, dont
/// les chiffres ont tous la même largeur.
///
/// Les deux familles sont des **polices variables** (axe `wght`). Une graisse
/// se règle toujours avec [weight] (ou `TextStyle.withWeight`), qui fixe à
/// la fois `fontWeight` et l'axe `wght` : un simple
/// `copyWith(fontWeight: …)` ne changerait pas le dessin des lettres.
///
/// Rampe des graisses (voir DESIGN.md) :
/// - 400 [regular] : texte, valeurs, métadonnées ;
/// - 500 [medium] : étiquettes, onglets, champs, puces ;
/// - 600 [semiBold] : titre d'une ligne ou d'une carte ;
/// - 700 [bold] : titres de section et de barre, signaux (priorité, alerte) ;
/// - 800 [extraBold] : titre d'écran, rare.
/// Pas de graisse fine, pas d'italique ni de majuscules pour le texte courant.
class AppFonts {
  AppFonts._();

  /// Familles déclarées dans pubspec.yaml (fichiers dans assets/fonts/).
  static const String family = 'Atkinson Hyperlegible Next';
  static const String monoFamily = 'Atkinson Hyperlegible Mono';

  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight extraBold = FontWeight.w800;

  /// Graisses déclarées dans pubspec.yaml pour chaque famille.
  static const Set<int> weights = {400, 500, 600, 700, 800};
  static const Set<int> monoWeights = {400, 500, 600, 700};

  /// Réglage de l'axe `wght` de la police variable pour [weight].
  static List<FontVariation> weight(FontWeight weight) => [
    FontVariation.weight(weight.value.toDouble()),
  ];

  /// Échelle typographique de Material (tailles en px logiques / hauteur de
  /// ligne). Les écrans utilisent plutôt `context.text`.
  static TextTheme textTheme() {
    TextStyle s(double size, double height, FontWeight w) => TextStyle(
      fontFamily: family,
      fontSize: size,
      height: height,
      fontWeight: w,
      fontVariations: weight(w),
      color: AppColors.navy,
    );

    return TextTheme(
      displaySmall: s(42, 1.1, extraBold),
      headlineMedium: s(30, 1.2, extraBold),
      headlineSmall: s(24, 1.25, extraBold),
      titleLarge: s(21, 1.3, bold),
      titleMedium: s(17, 1.4, semiBold),
      titleSmall: s(16, 1.4, semiBold),
      bodyLarge: s(17, 1.55, regular),
      bodyMedium: s(16, 1.5, regular),
      bodySmall: s(15, 1.45, regular),
      labelLarge: s(17, 1.2, semiBold),
      labelMedium: s(15, 1.3, medium),
      labelSmall: s(14, 1.3, medium),
    );
  }

  /// Constantes vitales, doses, numéros : chiffres à chasse fixe.
  static TextStyle vitals({double fontSize = 17, FontWeight weight = medium}) =>
      TextStyle(
        fontFamily: monoFamily,
        fontSize: fontSize,
        fontWeight: weight,
        fontVariations: AppFonts.weight(weight),
        height: 1.3,
        color: AppColors.navy,
      );
}

/// Change la graisse d'un style en réglant aussi l'axe de la police variable.
extension AppFontWeight on TextStyle {
  TextStyle withWeight(FontWeight weight) =>
      copyWith(fontWeight: weight, fontVariations: AppFonts.weight(weight));
}
