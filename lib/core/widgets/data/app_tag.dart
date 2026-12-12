import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Fond d'une étiquette.
enum AppTagStyle {
  /// Blanc, contour bleu clair.
  outlined,

  /// Bleu très clair, sans contour.
  tinted,

  /// Rose clair, sans contour (attente, hors norme).
  error,
}

/// Petite étiquette d'information : âge, médecin, état d'un examen…
class AppTag extends StatelessWidget {
  const AppTag({
    super.key,
    required this.label,
    this.icon,
    this.style = AppTagStyle.outlined,
    this.mono = false,
    this.color,
    this.trailing,
  });

  final String label;
  final AppIcons? icon;
  final AppTagStyle style;

  /// Chiffres à chasse fixe (valeurs, constantes).
  final bool mono;

  /// Couleur du texte (par défaut : bleu marine).
  final Color? color;

  /// Mot ajouté après le libellé (par exemple « bas » en rouge).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = color ?? p.ink;
    final textStyle = (mono ? context.text.tagMono : context.text.tag).copyWith(
      color: fg,
    );
    final decoration = switch (style) {
      AppTagStyle.outlined => AppShapes.box(
        color: p.surface,
        radius: AppDimens.radiusSm,
        borderColor: p.line,
      ),
      AppTagStyle.tinted => AppShapes.box(
        color: p.surfaceTint,
        radius: AppDimens.radiusSm,
      ),
      AppTagStyle.error => AppShapes.box(
        color: p.urgentTint,
        radius: AppDimens.radiusSm,
      ),
    };
    return Container(
      height: AppDimens.tagHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.tagPaddingH),
      decoration: decoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(icon!, size: AppDimens.iconSm, color: fg),
            const SizedBox(width: AppDimens.space6),
          ],
          Text(label, style: textStyle, maxLines: 1),
          if (trailing != null) ...[
            const SizedBox(width: AppDimens.space6),
            DefaultTextStyle.merge(style: context.text.tag, child: trailing!),
          ],
        ],
      ),
    );
  }
}
