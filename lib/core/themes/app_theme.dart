import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_diemens.dart';
import 'app_fonts.dart';
import 'app_text_styles.dart';

export 'app_fonts.dart' show AppFontWeight;
export 'app_text_styles.dart';

/// Thème de Lopitalo (clair uniquement pour l'instant).
///
/// Règles (AGENTS.md) :
/// - un écran ou un widget ne lit jamais `AppColors` : il passe par
///   `context.palette` (couleurs) et `context.text` (styles de texte) ;
/// - les dimensions viennent de `AppDimens` ;
/// - tous les coins arrondis sont des squircles ([AppShapes]).
class AppTheme {
  AppTheme._();

  static const double radiusSm = AppDimens.radiusSm;
  static const double radiusMd = AppDimens.radiusMd;
  static const double radiusLg = AppDimens.radiusLg;

  /// Hauteur minimale d'une cible tactile (boutons, champs).
  static const double minTouchTarget = AppDimens.minTouchTarget;

  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.sky,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.skyLight,
      onPrimaryContainer: AppColors.navy,
      secondary: AppColors.orange,
      onSecondary: AppColors.white,
      secondaryContainer: AppColors.orangeLight,
      onSecondaryContainer: AppColors.navy,
      tertiary: AppColors.link,
      onTertiary: AppColors.white,
      error: AppColors.priorityUrgent,
      onError: AppColors.white,
      errorContainer: AppColors.urgentLight,
      onErrorContainer: AppColors.navy,
      surface: AppColors.white,
      onSurface: AppColors.navy,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.white,
      surfaceContainerLow: AppColors.skyLight,
      surfaceContainer: AppColors.skyLight,
      surfaceContainerHigh: AppColors.skyLight,
      surfaceContainerHighest: AppColors.border,
      outline: AppColors.textSecondary,
      outlineVariant: AppColors.border,
      inverseSurface: AppColors.navy,
      onInverseSurface: AppColors.white,
      inversePrimary: AppColors.sky,
      scrim: AppColors.scrim,
      shadow: AppColors.shadow,
    );

    final textTheme = AppFonts.textTheme();
    final buttonShape = AppShapes.squircle(AppDimens.radiusMd);
    const buttonSize = Size(AppDimens.buttonMinWidth, AppDimens.buttonHeight);
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppDimens.buttonPaddingH,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.white,
      canvasColor: AppColors.white,
      fontFamily: AppFonts.family,
      textTheme: textTheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: AppColors.skyLight,
      hoverColor: AppColors.skyLight,
      extensions: const [AppPalette.light, AppTextStyles.standard],
      // Barres du haut blanches, comme le fond de l'application.
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.navy,
        elevation: AppDimens.space0,
        scrolledUnderElevation: AppDimens.space0,
        centerTitle: false,
        toolbarHeight: AppDimens.appBarHeight,
        titleSpacing: AppDimens.space0,
        titleTextStyle: AppTextStyles.standard.appBarTitle,
        // Barre d'état transparente (le blanc de la barre passe dessous) et
        // barre de navigation d'Android blanche, icônes sombres.
        systemOverlayStyle: AppSystemBars.light,
      ),
      // Action principale : orange, texte blanc.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: AppColors.white,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          elevation: AppDimens.space0,
          textStyle: AppTextStyles.standard.button,
        ),
      ),
      // Action secondaire : contour marine.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          side: const BorderSide(
            color: AppColors.navy,
            width: AppDimens.borderStrong,
          ),
          textStyle: AppTextStyles.standard.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.link,
          minimumSize: const Size(
            AppDimens.minTouchTarget,
            AppDimens.minTouchTarget,
          ),
          textStyle: AppTextStyles.standard.link,
          shape: buttonShape,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.skyLight,
        elevation: AppDimens.space0,
        margin: EdgeInsets.zero,
        shape: AppShapes.squircle(AppDimens.radiusMd),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: AppColors.orange,
        textColor: AppColors.white,
        textStyle: AppTextStyles.standard.badge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        border: InputBorder.none,
        hintStyle: AppTextStyles.standard.input.copyWith(
          color: AppColors.textSecondary,
        ),
        contentPadding: EdgeInsets.zero,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.link,
        selectionColor: AppColors.skyLight,
        selectionHandleColor: AppColors.link,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: AppDimens.borderThin,
        space: AppDimens.borderThin,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        elevation: AppDimens.space0,
        modalBackgroundColor: Colors.transparent,
        modalBarrierColor: AppColors.scrim,
      ),
      timePickerTheme: TimePickerThemeData(
        helpTextStyle: AppTextStyles.standard.caption,
        hourMinuteShape: AppShapes.squircle(AppDimens.radiusMd),
        dayPeriodShape: AppShapes.squircle(AppDimens.radiusMd),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: AppColors.white,
        shape: AppShapes.squircle(AppDimens.radiusXl),
        barrierColor: AppColors.scrim,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navy,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: AppShapes.squircle(AppDimens.radiusMd),
      ),
      scrollbarTheme: const ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(AppColors.dotInactive),
      ),
    );
  }
}

/// Couleurs de l'application, lues depuis le thème : `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette._();

  static const AppPalette light = AppPalette._();

  // Marque et action
  Color get brand => AppColors.sky;
  Color get action => AppColors.orange;
  Color get onAction => AppColors.white;
  Color get badge => AppColors.orange;
  Color get onBadge => AppColors.white;

  // Texte
  Color get ink => AppColors.navy;
  Color get inkSecondary => AppColors.textSecondary;
  Color get link => AppColors.link;
  Color get onDark => AppColors.white;
  Color get onDarkMuted => AppColors.textOnDarkMuted;

  // Surfaces
  Color get background => AppColors.white;
  Color get surface => AppColors.white;
  Color get surfaceTint => AppColors.skyLight;
  Color get activeNavItem => AppColors.orangeLight;
  Color get line => AppColors.border;
  Color get lineSoft => AppColors.borderSoft;
  Color get lineDashed => AppColors.borderDashed;
  Color get dotInactive => AppColors.dotInactive;
  Color get controlBorder => AppColors.controlBorder;
  Color get navInactive => AppColors.navInactive;
  Color get selected => AppColors.navy;
  Color get onSelected => AppColors.white;
  Color get scrim => AppColors.scrim;
  Color get shadow => AppColors.shadow;
  Color get camera => AppColors.camera;
  Color get transparent => AppColors.white.withValues(alpha: 0);

  // Graphiques et illustrations
  Color get chartBand => AppColors.chartBand;
  Color get chartLine => AppColors.navy;
  Color get chartSecondary => AppColors.sky;
  Color get timelineFuture => AppColors.timelineFuture;
  Color get skeleton => AppColors.skeleton;
  Color get miniRow => AppColors.miniRow;
  Color get miniRowBar => AppColors.miniRowBar;
  Color get miniRowFlash => AppColors.miniRowFlash;
  Color get tapRipple => AppColors.sky.withValues(alpha: 0.45);

  // Priorités et alarmes
  Color get priorityStandard => AppColors.priorityStandard;
  Color get onPriorityStandard => AppColors.white;
  Color get priorityWatch => AppColors.priorityWatch;
  Color get onPriorityWatch => AppColors.navy;
  Color get priorityUrgent => AppColors.priorityUrgent;
  Color get onPriorityUrgent => AppColors.white;
  Color get urgent => AppColors.priorityUrgent;
  Color get urgentTint => AppColors.urgentLight;
  Color get watchTint => AppColors.watchLight;
  Color get alarm => AppColors.navy;

  // États
  Color get statusActive => AppColors.statusActive;
  Color get statusPending => AppColors.priorityWatch;
  Color get statusInactive => AppColors.statusInactive;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) =>
      this;
}

/// Formes de Lopitalo : tous les coins arrondis sont des squircles.
abstract final class AppShapes {
  /// Bordure squircle, avec un contour facultatif dessiné à l'intérieur.
  static RoundedSuperellipseBorder squircle(
    double radius, {
    BorderSide side = BorderSide.none,
  }) => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.all(Radius.circular(radius)),
    side: side,
  );

  /// Squircle avec seulement certains coins arrondis.
  static RoundedSuperellipseBorder squircleOnly(
    BorderRadius radius, {
    BorderSide side = BorderSide.none,
  }) => RoundedSuperellipseBorder(borderRadius: radius, side: side);

  /// Décoration squircle : fond, contour intérieur et ombres facultatifs.
  static ShapeDecoration box({
    required Color color,
    double radius = AppDimens.radiusMd,
    Color? borderColor,
    double borderWidth = AppDimens.border,
    List<BoxShadow>? shadows,
  }) => ShapeDecoration(
    color: color,
    shadows: shadows,
    shape: squircle(
      radius,
      side: borderColor == null
          ? BorderSide.none
          : BorderSide(color: borderColor, width: borderWidth),
    ),
  );

  /// Ombre des cartes flottantes (illustrations, bandeaux).
  static List<BoxShadow> floating(AppPalette palette) => [
    BoxShadow(
      color: palette.shadow,
      blurRadius: AppDimens.space32,
      offset: const Offset(AppDimens.space0, AppDimens.space14),
    ),
  ];

  /// Ombre légère des cartes fantômes.
  static List<BoxShadow> soft(AppPalette palette) => [
    BoxShadow(
      color: palette.shadow.withValues(alpha: 0.08),
      blurRadius: AppDimens.space20,
      offset: const Offset(AppDimens.space0, AppDimens.space8),
    ),
  ];
}

/// Barres du système (heure et batterie en haut, navigation d'Android en
/// bas), réglées par l'`AppBar` de chaque page.
///
/// L'application s'affiche jusqu'aux bords de l'écran (`main.dart`) : les
/// deux barres sont transparentes et la page passe dessous (la couleur de
/// l'`AppBar` en haut, la barre du bas ou le fond de la page en bas, le
/// voile d'une feuille ouverte partout). On ne règle que la couleur des
/// icônes, sombres ou claires selon le fond.
abstract final class AppSystemBars {
  /// Page claire : barres transparentes, icônes sombres.
  static const SystemUiOverlayStyle light = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );

  /// Icônes adaptées aux couleurs de la page : [top] sous l'heure et la
  /// batterie (couleur de l'`AppBar`), [bottom] sous la navigation
  /// d'Android (fond du bas de la page). Icônes claires sur un fond foncé.
  static SystemUiOverlayStyle of({required Color top, required Color bottom}) {
    final topDark =
        ThemeData.estimateBrightnessForColor(top) == Brightness.dark;
    final bottomDark =
        ThemeData.estimateBrightnessForColor(bottom) == Brightness.dark;
    return light.copyWith(
      statusBarIconBrightness: topDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: topDark ? Brightness.dark : Brightness.light,
      systemNavigationBarIconBrightness: bottomDark
          ? Brightness.light
          : Brightness.dark,
    );
  }
}

/// Accès au thème depuis un widget.
extension AppThemeContext on BuildContext {
  /// Couleurs de l'application.
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;

  /// Styles de texte de l'application.
  AppTextStyles get text =>
      Theme.of(this).extension<AppTextStyles>() ?? AppTextStyles.standard;
}
