import 'package:flutter/material.dart';

import '../../animations/app_motion.dart';
import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Style d'un bouton.
enum AppButtonStyle {
  /// Action principale : orange, texte blanc. Une seule par écran.
  primary,

  /// Action secondaire : blanc, contour bleu marine.
  secondary,

  /// Action douce : bleu très clair, texte bleu marine.
  soft,

  /// Action risquée : contour et texte rouges.
  danger,

  /// Sur fond sombre ou rouge : transparent, contour et texte blancs.
  ghostOnDark,

  /// Sur fond rouge : blanc, texte rouge.
  whiteOnUrgent,
}

/// Taille d'un bouton.
enum AppButtonSize {
  /// 52 de haut.
  regular,

  /// 44 de haut, texte plus petit (dans une carte, un bandeau).
  small,

  /// 56 de haut (écran de rappel urgent).
  large,
}

/// Bouton de Lopitalo, coins squircle.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.style = AppButtonStyle.primary,
    this.size = AppButtonSize.regular,
    this.icon,
    this.expand = false,
    this.compact = false,
    this.isLoading = false,
  });

  /// Affiche la progression et bloque les appuis pendant le traitement.
  final bool isLoading;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonStyle style;
  final AppButtonSize size;
  final AppIcons? icon;

  /// Prend toute la largeur disponible.
  final bool expand;

  /// Marges intérieures réduites (deux boutons côte à côte).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final (bg, fg, border) = switch (style) {
      AppButtonStyle.primary => (p.action, p.onAction, null),
      AppButtonStyle.secondary => (p.surface, p.ink, p.ink),
      AppButtonStyle.soft => (p.surfaceTint, p.ink, null),
      AppButtonStyle.danger => (p.surface, p.urgent, p.urgent),
      AppButtonStyle.ghostOnDark => (p.transparent, p.onDark, p.onDark),
      AppButtonStyle.whiteOnUrgent => (p.surface, p.urgent, null),
    };
    final (height, padH, textStyle) = switch (size) {
      AppButtonSize.regular => (
        AppDimens.buttonHeight,
        compact ? AppDimens.buttonPaddingHCompact : AppDimens.buttonPaddingH,
        t.button,
      ),
      AppButtonSize.small => (
        AppDimens.buttonHeightSmall,
        AppDimens.buttonPaddingHSmall,
        t.buttonSmall,
      ),
      AppButtonSize.large => (
        AppDimens.fabSize,
        AppDimens.buttonPaddingH,
        t.button,
      ),
    };
    final enabled = onPressed != null && !isLoading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      value: isLoading ? 'Chargement en cours' : null,
      liveRegion: isLoading,
      excludeSemantics: true,
      onTap: enabled ? onPressed : null,
      child: Opacity(
        opacity: enabled || isLoading ? 1 : 0.5,
        child: Pressable(
          onTap: enabled ? onPressed : null,
          semanticLabel: label,
          builder: (context, pressed) => AnimatedContainer(
            duration: AppMotion.press,
            height: height,
            width: expand ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: padH),
            decoration: AppShapes.box(
              color: pressed
                  ? Color.alphaBlend(fg.withValues(alpha: 0.16), bg)
                  : bg,
              borderColor: border,
              borderWidth: AppDimens.borderStrong,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Visibility(
                  visible: !isLoading,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Row(
                    mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        AppIcon(icon!, color: fg),
                        const SizedBox(width: AppDimens.space8),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          style: textStyle.copyWith(color: fg),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isLoading)
                  Positioned.fill(
                    child: Center(
                      child: SizedBox.square(
                        dimension: AppDimens.iconLg,
                        child: CircularProgressIndicator(
                          strokeWidth: AppDimens.borderStrong,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
