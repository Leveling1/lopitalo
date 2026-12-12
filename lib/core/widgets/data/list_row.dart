import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Ligne de liste : élément à gauche, titre et sous-titre, élément à droite.
///
/// Avec [chevron], une flèche collée au bord droit indique qu'on ouvre un
/// écran. Les lignes d'une même liste se séparent avec [DividedColumn].
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    this.title,
    this.subtitle,
    this.titleWidget,
    this.subtitleWidget,
    this.leading,
    this.trailing,
    this.chevron = false,
    this.onTap,
    this.minHeight = AppDimens.rowMinHeight,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppDimens.space16,
      vertical: AppDimens.space12,
    ),
    this.gap = AppDimens.space12,
    this.highlighted = false,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.titleStyle,
  });

  final String? title;
  final String? subtitle;
  final Widget? titleWidget;
  final Widget? subtitleWidget;
  final Widget? leading;
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;
  final double minHeight;
  final EdgeInsets padding;
  final double gap;

  /// Ligne sélectionnée : fond bleu très clair.
  final bool highlighted;
  final CrossAxisAlignment crossAxisAlignment;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Pressable(
      onTap: onTap,
      selected: highlighted,
      builder: (context, pressed) => Container(
        constraints: BoxConstraints(minHeight: minHeight),
        // Fond d'appui ou de sélection arrondi (squircle).
        decoration: AppShapes.box(
          color: highlighted || pressed ? p.surfaceTint : p.transparent,
        ),
        padding: padding,
        child: Row(
          crossAxisAlignment: crossAxisAlignment,
          children: [
            if (leading != null) ...[leading!, SizedBox(width: gap)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ?titleWidget,
                  if (title != null) Text(title!, style: titleStyle ?? t.item),
                  ?subtitleWidget,
                  if (subtitle != null) Text(subtitle!, style: t.subtitle),
                ],
              ),
            ),
            if (trailing != null) ...[SizedBox(width: gap), trailing!],
            if (chevron) ...[
              SizedBox(width: gap),
              AppIcon(AppIcons.chevronRight, color: p.inkSecondary),
            ],
          ],
        ),
      ),
    );
  }
}

/// Colonne d'éléments séparés par un trait fin (lignes de liste).
class DividedColumn extends StatelessWidget {
  const DividedColumn({super.key, required this.children, this.indent = 0});

  final List<Widget> children;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final line = Container(
      height: AppDimens.borderThin,
      margin: EdgeInsets.only(left: indent),
      color: context.palette.line,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) line,
          children[i],
        ],
      ],
    );
  }
}
