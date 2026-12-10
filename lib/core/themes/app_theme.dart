import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

/// Thème Material de Lopitalo. Les valeurs viennent de DESIGN.md.
class AppTheme {
  AppTheme._();

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;

  /// Hauteur minimale d'une cible tactile (boutons, champs).
  static const double minTouchTarget = 48;

  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.sky,
      onPrimary: AppColors.navy,
      primaryContainer: AppColors.skyLight,
      onPrimaryContainer: AppColors.navy,
      secondary: AppColors.orange,
      onSecondary: AppColors.navy,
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
    );

    final textTheme = AppFonts.textTheme();
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMd),
    );
    const buttonSize = Size(64, minTouchTarget);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.white,
      fontFamily: AppFonts.family,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.sky,
        foregroundColor: AppColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      // Action principale : orange, texte marine.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: AppColors.navy,
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: AppFonts.extraBold,
          ),
        ),
      ),
      // Action secondaire : contour marine.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: buttonSize,
          shape: buttonShape,
          side: const BorderSide(color: AppColors.navy, width: 2),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.link,
          minimumSize: buttonSize,
          textStyle: textTheme.labelLarge,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.skyLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.skyLight,
        labelStyle: textTheme.labelMedium,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSm),
        ),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: AppColors.orange,
        textColor: AppColors.navy,
        textStyle: textTheme.labelSmall,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: _inputBorder(AppColors.border, 1.5),
        enabledBorder: _inputBorder(AppColors.border, 1.5),
        focusedBorder: _inputBorder(AppColors.link, 2),
        errorBorder: _inputBorder(AppColors.priorityUrgent, 1.5),
        focusedErrorBorder: _inputBorder(AppColors.priorityUrgent, 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.orangeLight,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelSmall),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: AppColors.navy),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navy,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.white,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMd),
        borderSide: BorderSide(color: color, width: width),
      );
}
