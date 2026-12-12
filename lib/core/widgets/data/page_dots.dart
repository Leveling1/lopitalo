import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Points de pagination : la page courante est un trait allongé.
class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Page ${index + 1} sur $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: AppDimens.space8),
            AnimatedContainer(
              duration: AppMotion.standard,
              curve: AppMotion.standardCurve,
              width: i == index ? AppDimens.pageDotActive : AppDimens.pageDot,
              height: AppDimens.pageDot,
              decoration: AppShapes.box(
                color: i == index ? p.selected : p.dotInactive,
                radius: AppDimens.pageDot / 2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
