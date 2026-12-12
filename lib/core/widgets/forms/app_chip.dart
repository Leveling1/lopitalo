import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Puce de choix ou de filtre ; choisie, elle passe en bleu marine.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.icon,
    this.onTap,
  });

  final String label;
  final bool selected;
  final AppIcons? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.onSelected : p.ink;
    return Pressable(
      onTap: onTap ?? () {},
      selected: selected,
      semanticLabel: label,
      builder: (context, pressed) => AnimatedContainer(
        duration: AppMotion.standard,
        height: AppDimens.chipHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.chipPaddingH),
        decoration: AppShapes.box(
          color: selected
              ? p.selected
              : pressed
              ? p.surfaceTint
              : p.surface,
          borderColor: selected ? null : p.line,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              AppIcon(icon!, size: AppDimens.iconMd, color: fg),
              const SizedBox(width: AppDimens.space6),
            ],
            Text(label, style: context.text.chip.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}

/// Puces qui passent à la ligne.
class ChipWrap extends StatelessWidget {
  const ChipWrap({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppDimens.space8,
    runSpacing: AppDimens.space8,
    children: children,
  );
}

/// Puces sur une seule ligne, qui défilent si elles débordent.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: padding,
    child: Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: AppDimens.space8),
          children[i],
        ],
      ],
    ),
  );
}
