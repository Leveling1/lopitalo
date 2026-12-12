import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Choix exclusif entre quelques options (onglets d'une liste, sexe…).
class SegmentedControl extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.labels,
    required this.selected,
    this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppDimens.space4),
      decoration: AppShapes.box(color: p.surfaceTint),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: AppDimens.space4),
            Expanded(
              child: Pressable(
                onTap: () => onChanged?.call(i),
                selected: i == selected,
                semanticLabel: labels[i],
                builder: (context, _) => AnimatedContainer(
                  duration: AppMotion.standard,
                  height: AppDimens.segmentHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.space8,
                  ),
                  alignment: Alignment.center,
                  decoration: AppShapes.box(
                    color: i == selected ? p.surface : p.surfaceTint,
                    radius: AppDimens.radiusSm,
                    borderColor: i == selected ? p.line : null,
                  ),
                  child: Text(
                    labels[i],
                    style: context.text.chip,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
