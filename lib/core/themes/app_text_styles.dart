import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

/// Styles de texte nommés des maquettes, lus avec `context.text`.
///
/// Atkinson Hyperlegible Next pour le texte, et sa version Mono pour les
/// chiffres : constantes, lits, heures, codes. Les tailles suivent la
/// typographie de DESIGN.md ; le réglage de taille du texte du téléphone
/// s'applique par-dessus (jamais bloqué).
///
/// Hiérarchie : **un seul gras par ligne**. Le gras (700, 800) est un signal
/// réservé aux titres, aux priorités et aux alertes ; le titre d'une ligne
/// est en 600, les étiquettes et commandes en 500, le reste en 400. Pour
/// changer une graisse : `style.withWeight(...)`, jamais
/// `copyWith(fontWeight: ...)` (voir [AppFonts]).
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles._();

  static const AppTextStyles standard = AppTextStyles._();

  static const String _sans = AppFonts.family;
  static const String _mono = AppFonts.monoFamily;

  /// Texte, valeurs, métadonnées.
  static const FontWeight _r = AppFonts.regular;

  /// Étiquettes, onglets, champs, puces, liens discrets.
  static const FontWeight _md = AppFonts.medium;

  /// Titre d'une ligne ou d'une carte, boutons.
  static const FontWeight _sb = AppFonts.semiBold;

  /// Titres de section et de barre ; signaux (priorité, alerte).
  static const FontWeight _b = AppFonts.bold;

  /// Titre d'écran.
  static const FontWeight _x = AppFonts.extraBold;

  static const Color _ink = AppColors.navy;
  static const Color _ink2 = AppColors.textSecondary;

  static TextStyle _s(double size, double h, FontWeight w, [Color c = _ink]) =>
      TextStyle(
        fontFamily: _sans,
        fontSize: size,
        height: h,
        fontWeight: w,
        fontVariations: AppFonts.weight(w),
        color: c,
        leadingDistribution: TextLeadingDistribution.even,
      );

  static TextStyle _m(double size, double h, FontWeight w, [Color c = _ink]) =>
      TextStyle(
        fontFamily: _mono,
        fontSize: size,
        height: h,
        fontWeight: w,
        fontVariations: AppFonts.weight(w),
        color: c,
        leadingDistribution: TextLeadingDistribution.even,
      );

  // Titres
  TextStyle get display => _s(42, 1.1, _x);
  TextStyle get headlineMedium => _s(30, 1.2, _x);
  TextStyle get headlineSmall => _s(24, 1.25, _x);
  TextStyle get titleLarge => _s(21, 1.3, _b);
  TextStyle get titleMedium => _s(17, 1.4, _sb);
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
  /// Titre d'une ligne ou d'une carte (`.t`) : le seul texte appuyé de la
  /// ligne.
  TextStyle get item => _s(17, 1.3, _sb);
  TextStyle get itemSmall => _s(16, 1.3, _sb);

  /// Sous-titre (`.s`).
  TextStyle get subtitle => _s(15, 1.4, _r, _ink2);

  /// Sous-titre qui signale un problème (raison en rouge d'une carte).
  TextStyle get subtitleAlert => _s(15, 1.4, _sb, AppColors.priorityUrgent);

  /// Légende (`.xs`).
  TextStyle get caption => _s(14, 1.35, _r, _ink2);

  /// Texte secondaire en bleu marine (contenu d'une note courte).
  TextStyle get subtitleInk => _s(15, 1.4, _r);

  /// Ancienne valeur dans le détail d'une modification.
  TextStyle get changeLarge => _s(18, 1.4, _r, _ink2);

  /// Nouvelle valeur d'une modification.
  TextStyle get subtitleStrong => _s(15, 1.4, _sb);

  /// Heure discrète (chiffres en Mono).
  TextStyle get monoSubtitle => _m(15, 1.4, _r, _ink2);

  /// Légende appuyée : retard en rouge, valeur hors norme, groupe de menu.
  TextStyle get captionBold => _s(14, 1.35, _sb, _ink2);
  TextStyle get dayHeader =>
      _s(14, 1.35, _sb, _ink2).copyWith(letterSpacing: 0.56);

  // Barres
  TextStyle get appBarTitle => _s(21, 1.25, _b);
  TextStyle get appBarSubtitle => _s(14, 1.3, _r, _ink2);
  TextStyle get desktopTitle => _s(24, 1.25, _b);

  /// Titre de section : un cran au-dessus du titre des cartes qu'il
  /// regroupe (taille et graisse).
  TextStyle get section => _s(19, 1.3, _b);
  TextStyle get sectionMeta => _s(15, 1.4, _r, _ink2);
  TextStyle get sectionLink => _s(15, 1.4, _md, AppColors.link);
  TextStyle get navLabel => _s(14, 1.3, _r, AppColors.navInactive);
  TextStyle get navLabelActive => _s(14, 1.3, _sb, AppColors.sky);
  TextStyle get sideNav => _s(16, 1.3, _md);
  TextStyle get sideNavActive => _s(16, 1.3, _sb);
  TextStyle get sideNavUser => _s(16, 1.3, _sb);
  TextStyle get searchPlaceholder => _s(16, 1.3, _r, _ink2);
  TextStyle get offlineStatus => _s(15, 1.3, _r);
  TextStyle get sideNavGroup => _s(14, 1.3, _r, _ink2);
  TextStyle get tab => _s(15, 1.3, _md, _ink2);
  TextStyle get tabActive => _s(15, 1.3, _sb);

  // Actions
  TextStyle get button => _s(17, 1.2, _sb, AppColors.white);
  TextStyle get buttonSmall => _s(15, 1.2, _sb, AppColors.white);
  TextStyle get link => _s(17, 1.2, _sb, AppColors.link);
  TextStyle get linkSmall => _s(15, 1.3, _md, AppColors.link);

  // Étiquettes
  TextStyle get tag => _s(14, 1, _md);
  TextStyle get tagMono => _m(14, 1, _md);
  TextStyle get priority => _s(15, 1, _b, AppColors.white);
  TextStyle get prioritySmall => _s(14, 1, _b, AppColors.white);

  /// Priorité discrète (cartes « à voir », plan des lits) : la raison écrite
  /// à côté porte déjà l'alerte.
  TextStyle get priorityTiny => _s(14, 1, _md, AppColors.white);
  TextStyle get chip => _s(15, 1.2, _md);
  TextStyle get badge => _s(14, 1.43, _b, AppColors.white);
  TextStyle get status => _s(14, 1.3, _md);
  TextStyle get avatarSmall => _s(14, 1, _b);
  TextStyle get avatar => _s(15, 1, _b);
  TextStyle get avatarLarge => _s(21, 1, _b);

  // Formulaires
  TextStyle get fieldLabel => _s(15, 1.3, _md);
  TextStyle get input => _s(17, 1.3, _r);
  TextStyle get hint => _s(15, 1.4, _r, _ink2);
  TextStyle get hintError => _s(15, 1.4, _sb, AppColors.priorityUrgent);

  // Chiffres (Mono)

  TextStyle get queueWait => _m(17, 1.3, _sb);
  TextStyle get barValue => _m(16, 1.3, _md);

  /// Délai choisi dans une liste (« 2 h », « 10 min »).
  TextStyle get delayValue => _m(16, 1.3, _md);
  TextStyle get bedDay => _m(14, 1.3, _r, _ink2);
  TextStyle get bedChip => _m(14, 1, _sb);
  TextStyle get wizardStep => _m(15, 1, _b);

  /// Numéro de lit : l'identifiant, toujours appuyé.
  TextStyle get bed => _m(17, 1.2, _b);

  /// Valeur (constante, compteur, heure) dans une liste ou un tableau.
  TextStyle get mono => _m(17, 1.3, _md);

  /// Valeur qui doit ressortir : hors norme (en rouge), chiffre clé.
  TextStyle get monoStrong => _m(17, 1.3, _b);
  TextStyle get monoRegular => _m(15, 1.3, _r, _ink2);
  TextStyle get monoSmall => _m(15, 1.3, _md);
  TextStyle get stat => _m(26, 1.1, _b);
  TextStyle get kpi => _m(34, 1.1, _b);
  TextStyle get vitalInput => _m(24, 1.2, _md);
  TextStyle get resultInput => _m(22, 1.2, _md);
  TextStyle get otp => _m(24, 1, _sb);
  TextStyle get keypad => _m(28, 1, _r);
  TextStyle get alarmBig => _m(64, 1, _b, AppColors.white);
  TextStyle get activationCode => _m(26, 1.2, _b).copyWith(letterSpacing: 2);
  TextStyle get chartCaption => _s(13, 1, _r, _ink2);
  TextStyle get chartCaptionBold => _s(13, 1, _sb);
  TextStyle get chartLabel => _m(13, 1, _r, _ink2);
  TextStyle get chartValue => _m(13, 1, _sb);

  // Tableaux
  TextStyle get tableHeader => _s(14, 1.3, _sb, _ink2);
  TextStyle get tableCell => _s(16, 1.4, _r);
  TextStyle get tableCellBold => _s(16, 1.4, _sb);

  // Illustrations de l'onboarding (échelle 1) : mêmes rôles que l'interface
  // qu'elles miniaturisent.
  TextStyle get illTitle => _s(15, 1.2, _b);
  TextStyle get illTitleSmall => _s(13.5, 1.2, _b);
  TextStyle get illRow => _s(13.5, 1.2, _sb);
  TextStyle get illChip => _s(12, 1, _md);
  TextStyle get illPriority => _s(11, 1, _sb);
  TextStyle get illFree => _s(11, 1, _md, _ink2);
  TextStyle get illAvatar => _s(14, 1, _b);
  TextStyle get keyHint => _m(13, 1, _b);
  TextStyle get illText => _s(12, 1.3, _r, _ink2);
  TextStyle get illLabel => _s(13, 1.2, _sb);
  TextStyle get illPhoneLabel => _s(12, 1.2, _sb, _ink2);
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
