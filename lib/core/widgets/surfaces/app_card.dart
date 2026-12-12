import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Fond d'une carte.
enum AppCardStyle {
  /// Bleu très clair, sans contour.
  filled,

  /// Blanche avec un contour bleu clair (comme les champs) ; bleu clair à
  /// l'appui.
  outlined,
}

/// Contour mis en avant d'une carte.
enum AppCardEmphasis {
  none,

  /// Contour bleu marine épais : élément choisi.
  selected,

  /// Contour bleu lien : nouveau résultat.
  highlighted,

  /// Contour bleu marine de 2 : option recommandée.
  strong,
}

/// Carte aux coins squircle, appuyable si [onTap] est donné.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.style = AppCardStyle.filled,
    this.emphasis = AppCardEmphasis.none,
    this.padding = const EdgeInsets.all(AppDimens.space16),
    this.radius = AppDimens.radiusMd,
    this.color,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final AppCardStyle style;
  final AppCardEmphasis emphasis;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Fond imposé (rare : alerte jaune…).
  final Color? color;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      selected: emphasis == AppCardEmphasis.selected,
      builder: (context, pressed) {
        final background =
            color ??
            switch (style) {
              AppCardStyle.filled => p.surfaceTint,
              AppCardStyle.outlined => pressed ? p.surfaceTint : p.surface,
            };
        final (borderColor, borderWidth) = switch (emphasis) {
          AppCardEmphasis.selected => (p.selected, AppDimens.borderSelected),
          AppCardEmphasis.highlighted => (p.link, AppDimens.borderStrong),
          AppCardEmphasis.strong => (p.ink, AppDimens.borderStrong),
          AppCardEmphasis.none =>
            style == AppCardStyle.outlined
                ? (p.line, AppDimens.border)
                : (null, AppDimens.border),
        };
        return AnimatedContainer(
          duration: AppMotion.press,
          padding: padding,
          decoration: AppShapes.box(
            color: background,
            radius: radius,
            borderColor: borderColor,
            borderWidth: borderWidth,
          ),
          child: child,
        );
      },
    );
  }
}
