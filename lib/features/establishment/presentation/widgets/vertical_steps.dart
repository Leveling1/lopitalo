import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/animations/press/pressable.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';

/// Étapes de l'inscription, l'une sous l'autre (ordinateur).
class VerticalSteps extends StatelessWidget {
  const VerticalSteps({
    super.key,
    required this.labels,
    required this.current,
    required this.onSelected,
  });

  final List<String> labels;

  /// Étape en cours, à partir de 0.
  final int current;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.space4),
          _Step(
            index: i,
            label: labels[i],
            done: i < current,
            active: i == current,
            onTap: () => onSelected(i),
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.label,
    required this.done,
    required this.active,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool done;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Pressable(
      onTap: onTap,
      scale: 1,
      selected: active,
      semanticLabel: 'Étape ${index + 1} : $label',
      builder: (context, pressed) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space12,
          vertical: AppDimens.space10,
        ),
        decoration: AppShapes.box(
          color: active || pressed ? p.surfaceTint : p.transparent,
        ),
        child: Row(
          children: [
            Container(
              width: AppDimens.wizardStepBox,
              height: AppDimens.wizardStepBox,
              alignment: Alignment.center,
              decoration: AppShapes.box(
                color: done ? p.ink : p.transparent,
                radius: AppDimens.radiusSm,
                borderColor: done
                    ? null
                    : active
                    ? p.ink
                    : p.controlBorder,
                borderWidth: AppDimens.borderStrong,
              ),
              child: done
                  ? AppIcon(
                      AppIcons.check,
                      size: AppDimens.iconMd,
                      color: p.onDark,
                    )
                  : Text('${index + 1}', style: t.wizardStep),
            ),
            const SizedBox(width: AppDimens.space14),
            Expanded(child: Text(label, style: t.bodyInk)),
          ],
        ),
      ),
    );
  }
}
