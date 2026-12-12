import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

/// Styles de texte nommés des maquettes, lus avec `context.text`.
///
/// Atkinson Hyperlegible Next (400, 700, 800) pour le texte, et sa version
/// Mono (400, 700) pour les chiffres : constantes, lits, heures, codes.
/// Les tailles suivent la typographie de DESIGN.md ; le réglage de taille du
/// texte du téléphone s'applique par-dessus (jamais bloqué).
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles._();

  static const AppTextStyles standard = AppTextStyles._();

  static const String _sans = AppFonts.family;
  static const String _mono = AppFonts.monoFamily;
  static const FontWeight _r = AppFonts.regular;
  static const FontWeight _b = AppFonts.bold;
  static const FontWeight _x = AppFonts.extraBold;
  static const Color _ink = AppColors.navy;
  static const Color _ink2 = AppColors.textSecondary;

  static TextStyle _s(double size, double h, FontWeight w, [Color c = _ink]) =>
      TextStyle(
        fontFamily: _sans,
        fontSize: size,
        height: h,
        fontWeight: w,
        color: c,
        leadingDistribution: TextLeadingDistribution.even,
      );

  static TextStyle _m(double size, double h, FontWeight w, [Color c = _ink]) =>
      TextStyle(
        fontFamily: _mono,
        fontSize: size,
        height: h,
        fontWeight: w,
        color: c,
        leadingDistribution: TextLeadingDistribution.even,
      );

  // Titres
  TextStyle get display => _s(42, 1.1, _x);
  TextStyle get headlineMedium => _s(30, 1.2, _x);
  TextStyle get headlineSmall => _s(24, 1.25, _x);
  TextStyle get titleLarge => _s(21, 1.3, _x);
  TextStyle get titleMedium => _s(17, 1.4, _b);
  TextStyle get onboardingTitle => _s(26, 1.2, _x);
  TextStyle get onboardingTitleLarge => _s(40, 1.15, _x);

  // Corps de texte (gris bleuté par défaut)
  TextStyle get bodyLarge => _s(17, 1.55, _r, _ink2);
  TextStyle get bodyLargeOnboarding => _s(19, 1.55, _r, _ink2);
  TextStyle get bodyOnboardingDesktop => _s(18, 1.55, _r, _ink2);
  TextStyle get body => _s(16, 1.5, _r, _ink2);
  TextStyle get bodyInk => _s(16, 1.5, _r);
  TextStyle get bodySmall => _s(15, 1.45, _r, _ink2);

  // Listes et cartes
  /// Titre d'une ligne ou d'une carte (`.t`).
  TextStyle get item => _s(17, 1.3, _b);
  TextStyle get itemSmall => _s(16, 1.3, _b);

  /// Sous-titre (`.s`).
  TextStyle get subtitle => _s(15, 1.4, _r, _ink2);

  /// Légende (`.xs`).
  TextStyle get caption => _s(14, 1.35, _r, _ink2);

  /// Texte secondaire en bleu marine (contenu d'une note courte).
  TextStyle get subtitleInk => _s(15, 1.4, _r);

  /// Ancienne valeur dans le détail d'une modification.
  TextStyle get changeLarge => _s(18, 1.4, _r, _ink2);

  /// Nouvelle valeur d'une modification.
  TextStyle get subtitleStrong => _s(15, 1.4, _b);

  /// Heure discrète (chiffres en Mono).
  TextStyle get monoSubtitle => _m(15, 1.4, _r, _ink2);
  TextStyle get captionBold => _s(14, 1.35, _b, _ink2);
  TextStyle get dayHeader =>
      _s(14, 1.35, _b, _ink2).copyWith(letterSpacing: 0.56);

  // Barres
  TextStyle get appBarTitle => _s(21, 1.25, _x);
  TextStyle get appBarSubtitle => _s(14, 1.3, _r, _ink2);
  TextStyle get desktopTitle => _s(24, 1.25, _x);
  TextStyle get section => _s(17, 1.4, _b);
  TextStyle get sectionMeta => _s(15, 1.4, _r, _ink2);
  TextStyle get sectionLink => _s(15, 1.4, _b, AppColors.link);
  TextStyle get navLabel => _s(14, 1.3, _r, AppColors.navInactive);
  TextStyle get navLabelActive => _s(14, 1.3, _b, AppColors.sky);
  TextStyle get sideNav => _s(16, 1.3, _b);
  TextStyle get sideNavUser => _s(16, 1.3, _b);
  TextStyle get searchPlaceholder => _s(16, 1.3, _r, _ink2);
  TextStyle get offlineStatus => _s(15, 1.3, _r);
  TextStyle get sideNavGroup => _s(14, 1.3, _r, _ink2);
  TextStyle get tab => _s(15, 1.3, _b, _ink2);
  TextStyle get tabActive => _s(15, 1.3, _b);

  // Actions
  TextStyle get button => _s(17, 1.2, _b, AppColors.white);
  TextStyle get buttonSmall => _s(15, 1.2, _b, AppColors.white);
  TextStyle get link => _s(17, 1.2, _b, AppColors.link);
  TextStyle get linkSmall => _s(15, 1.3, _b, AppColors.link);

  // Étiquettes
  TextStyle get tag => _s(14, 1, _b);
  TextStyle get tagMono => _m(14, 1, _b);
  TextStyle get priority => _s(15, 1, _b, AppColors.white);
  TextStyle get prioritySmall => _s(14, 1, _b, AppColors.white);
  TextStyle get priorityTiny => _s(12, 1, _r, AppColors.white);
  TextStyle get priorityMini => _s(11, 1, _b, AppColors.white);
  TextStyle get chip => _s(15, 1.2, _b);
  TextStyle get badge => _s(14, 1.43, _b, AppColors.white);
  TextStyle get status => _s(14, 1.3, _b);
  TextStyle get avatarSmall => _s(14, 1, _x);
  TextStyle get avatar => _s(15, 1, _x);
  TextStyle get avatarLarge => _s(21, 1, _x);

  // Formulaires
  TextStyle get fieldLabel => _s(15, 1.3, _b);
  TextStyle get input => _s(17, 1.3, _r);
  TextStyle get hint => _s(15, 1.4, _r, _ink2);
  TextStyle get hintError => _s(15, 1.4, _b, AppColors.priorityUrgent);

  // Chiffres (Mono)

  TextStyle get queueWait => _m(17, 1.3, _b);
  TextStyle get barValue => _m(16, 1.3, _b);

  /// Délai choisi dans une liste (« 2 h », « 10 min »).
  TextStyle get delayValue => _m(16, 1.3, _b);
  TextStyle get bedDay => _m(14, 1.3, _r, _ink2);
  TextStyle get bedChip => _m(14, 1, _b);
  TextStyle get wizardStep => _m(15, 1, _b);
  TextStyle get bed => _m(17, 1.2, _b);
  TextStyle get mono => _m(17, 1.3, _b);
  TextStyle get monoRegular => _m(15, 1.3, _r, _ink2);
  TextStyle get monoSmall => _m(15, 1.3, _b);
  TextStyle get monoCaption => _m(13, 1.3, _r, _ink2);
  TextStyle get stat => _m(26, 1.1, _b);
  TextStyle get kpi => _m(34, 1.1, _b);
  TextStyle get vitalInput => _m(24, 1.2, _b);
  TextStyle get resultInput => _m(22, 1.2, _b);
  TextStyle get otp => _m(24, 1, _b);
  TextStyle get keypad => _m(28, 1, _r);
  TextStyle get alarmBig => _m(64, 1, _b, AppColors.white);
  TextStyle get activationCode => _m(26, 1.2, _b).copyWith(letterSpacing: 2);
  TextStyle get chartCaption => _s(13, 1, _r, _ink2);
  TextStyle get chartCaptionBold => _s(13, 1, _b);
  TextStyle get chartLabel => _m(13, 1, _r, _ink2);
  TextStyle get chartValue => _m(13, 1, _b);

  // Tableaux
  TextStyle get tableHeader => _s(14, 1.3, _b, _ink2);
  TextStyle get tableCell => _s(16, 1.4, _r);
  TextStyle get tableCellBold => _s(16, 1.4, _b);

  // Illustrations de l'onboarding (échelle 1)
  TextStyle get illTitle => _s(15, 1.2, _x);
  TextStyle get illTitleSmall => _s(13.5, 1.2, _x);
  TextStyle get illRow => _s(13.5, 1.2, _b);
  TextStyle get illChip => _s(12, 1, _b);
  TextStyle get illPriority => _s(11, 1, _b);
  TextStyle get illFree => _s(11, 1, _b, _ink2);
  TextStyle get illAvatar => _s(14, 1, _x);
  TextStyle get keyHint => _m(13, 1, _b);
  TextStyle get illText => _s(12, 1.3, _r, _ink2);
  TextStyle get illLabel => _s(13, 1.2, _b);
  TextStyle get illPhoneLabel => _s(12, 1.2, _b, _ink2);
  TextStyle get illMono => _m(13, 1.2, _r, _ink2);
  TextStyle get illBed => _m(15, 1, _b);

  @override
  AppTextStyles copyWith() => this;

  @override
  AppTextStyles lerp(
    covariant ThemeExtension<AppTextStyles>? other,
    double t,
  ) => this;
}
