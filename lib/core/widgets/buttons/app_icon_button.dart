import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../data/app_badge.dart';
import '../icons/app_icon.dart';

/// Bouton icône 48 × 48 (barre du haut, actions d'une ligne).
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.badge,
    this.color,
    this.child,
  });

  final AppIcons icon;

  /// Nom lu par le lecteur d'écran.
  final String label;
  final VoidCallback? onPressed;
  final int? badge;
  final Color? color;

  /// Contenu à la place de l'icône (avatar du compte).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: Opacity(
        opacity: onPressed != null ? 1 : 0.5,
        child: Pressable(
          onTap: onPressed,
          semanticLabel: label,
          builder: (context, pressed) => Container(
            width: AppDimens.minTouchTarget,
            height: AppDimens.minTouchTarget,
            decoration: AppShapes.box(
              color: pressed ? p.surfaceTint : p.transparent,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                child ?? AppIcon(icon, color: color ?? p.ink),
                if (badge != null)
                  Positioned(
                    top: AppDimens.space4,
                    right: AppDimens.space2,
                    child: AppBadge(badge!),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
