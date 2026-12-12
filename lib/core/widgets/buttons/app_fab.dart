import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Bouton flottant orange : icône et texte blancs, ou icône seule.
class AppFab extends StatelessWidget {
  const AppFab({
    super.key,
    required this.icon,
    this.label,
    this.semanticLabel,
    this.onPressed,
  });

  final AppIcons icon;

  /// Texte ; sans texte, le bouton est un carré de 56.
  final String? label;
  final String? semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onPressed ?? () {},
      semanticLabel: semanticLabel ?? label,
      builder: (context, _) => Container(
        height: AppDimens.fabSize,
        width: label == null ? AppDimens.fabSize : null,
        padding: label == null
            ? null
            : const EdgeInsets.only(
                left: AppDimens.space16,
                right: AppDimens.space20,
              ),
        decoration: AppShapes.box(color: p.action, radius: AppDimens.radiusLg),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(icon, color: p.onAction),
            if (label != null) ...[
              const SizedBox(width: AppDimens.space8),
              Text(label!, style: context.text.button),
            ],
          ],
        ),
      ),
    );
  }
}
