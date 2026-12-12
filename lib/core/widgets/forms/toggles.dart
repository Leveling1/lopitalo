import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Interrupteur : bleu marine allumé, gris éteint.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged?.call(!value),
        child: AnimatedContainer(
          duration: AppMotion.standard,
          width: AppDimens.switchWidth,
          height: AppDimens.switchHeight,
          padding: const EdgeInsets.all(AppDimens.space4),
          decoration: BoxDecoration(
            color: value ? p.selected : p.dotInactive,
            borderRadius: BorderRadius.circular(AppDimens.switchHeight / 2),
          ),
          child: AnimatedAlign(
            duration: AppMotion.standard,
            curve: AppMotion.standardCurve,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: AppDimens.switchKnob,
              height: AppDimens.switchKnob,
              decoration: BoxDecoration(
                color: p.surface,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Case à cocher carrée aux coins squircle.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.large = false,
    this.alert = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Grande case (tâches à faire).
  final bool large;

  /// Contour rouge (tâche en retard).
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final side = large ? AppDimens.checkboxSizeLarge : AppDimens.checkboxSize;
    return Semantics(
      checked: value,
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: AppMotion.standard,
          width: side,
          height: side,
          decoration: AppShapes.box(
            color: value ? p.selected : p.transparent,
            radius: AppDimens.radiusSm,
            borderColor: value ? null : (alert ? p.urgent : p.controlBorder),
            borderWidth: AppDimens.borderStrong,
          ),
          child: value
              ? Center(
                  child: AppIcon(
                    AppIcons.check,
                    size: large ? AppDimens.iconLg : AppDimens.iconSm,
                    color: p.onSelected,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

/// Bouton radio rond.
class AppRadio extends StatelessWidget {
  const AppRadio({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnimatedContainer(
      duration: AppMotion.standard,
      width: AppDimens.checkboxSize,
      height: AppDimens.checkboxSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? p.selected : p.controlBorder,
          width: selected ? AppDimens.radioDot : AppDimens.borderStrong,
          strokeAlign: BorderSide.strokeAlignInside,
        ),
      ),
    );
  }
}

/// Ligne de choix avec un bouton radio (type de sortie, service affiché).
class RadioRow extends StatelessWidget {
  const RadioRow({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.bold = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Pressable(
      onTap: onTap ?? () {},
      scale: 1,
      selected: selected,
      semanticLabel: label,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppDimens.minTouchTarget),
        child: Row(
          children: [
            AppRadio(selected: selected),
            const SizedBox(width: AppDimens.space12),
            Expanded(child: Text(label, style: bold ? t.itemSmall : t.bodyInk)),
          ],
        ),
      ),
    );
  }
}

/// Ligne avec une case à cocher (droits d'un rôle, examens).
class CheckRow extends StatelessWidget {
  const CheckRow({
    super.key,
    required this.label,
    required this.value,
    this.onChanged,
    this.textStyle,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => onChanged?.call(!value),
      scale: 1,
      semanticLabel: label,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(
          minHeight: AppDimens.rowMinHeightSmall,
        ),
        color: pressed
            ? context.palette.surfaceTint
            : context.palette.transparent,
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
        child: Row(
          children: [
            AppCheckbox(value: value),
            const SizedBox(width: AppDimens.space14),
            Expanded(child: Text(label, style: textStyle ?? context.text.item)),
          ],
        ),
      ),
    );
  }
}

/// Ligne de réglage avec un interrupteur.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.locked = false,
    this.onChanged,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppDimens.space16,
      vertical: AppDimens.space14,
    ),
    this.minHeight = AppDimens.rowMinHeight,
  });

  final String title;
  final String? subtitle;
  final bool value;

  /// Marges ; zéro quand la ligne est déjà dans un bloc à marges.
  final EdgeInsets padding;
  final double minHeight;

  /// Réglage qu'on ne peut pas couper (cadenas).
  final bool locked;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.item),
                if (subtitle != null) Text(subtitle!, style: t.subtitle),
              ],
            ),
          ),
          if (locked) ...[
            AppIcon(AppIcons.lock, color: context.palette.ink),
            const SizedBox(width: AppDimens.space14),
          ],
          AppSwitch(value: value, onChanged: locked ? null : onChanged),
        ],
      ),
    );
  }
}
