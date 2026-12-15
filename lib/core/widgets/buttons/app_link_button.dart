import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Lien d'action en bleu (« Se connecter », « Changer », « Retour »).
///
/// Zone tactile d'au moins 48 × 48, sauf si [dense] (lien dans un texte ou
/// une carte, où la ligne entière est déjà appuyable).
class AppLinkButton extends StatelessWidget {
  const AppLinkButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.trailingIcon,
    this.dense = false,
    this.small = false,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppIcons? icon;
  final AppIcons? trailingIcon;
  final bool dense;

  /// Texte en 15 (dans une ligne de section).
  final bool small;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.palette.link;
    final style = (small ? context.text.linkSmall : context.text.link).copyWith(
      color: c,
    );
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
            decoration: AppShapes.box(
              color: pressed
                  ? context.palette.surfaceTint
                  : context.palette.transparent,
            ),
            constraints: dense
                ? null
                : const BoxConstraints(
                    minHeight: AppDimens.minTouchTarget,
                    minWidth: AppDimens.minTouchTarget,
                  ),
            padding: dense
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(horizontal: AppDimens.space8),
            alignment: dense ? null : Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  AppIcon(icon!, size: AppDimens.iconLg, color: c),
                  const SizedBox(width: AppDimens.space4),
                ],
                Flexible(child: Text(label, style: style)),
                if (trailingIcon != null) ...[
                  const SizedBox(width: AppDimens.space8),
                  AppIcon(trailingIcon!, size: AppDimens.iconLg, color: c),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
