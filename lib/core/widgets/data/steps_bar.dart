import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Avancement d'un parcours en étapes : un trait par étape.
class StepsBar extends StatelessWidget {
  const StepsBar({
    super.key,
    required this.total,
    required this.done,
    this.padding = const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space12,
      AppDimens.space16,
      AppDimens.space0,
    ),
  });

  final int total;

  /// Nombre d'étapes faites (y compris l'étape en cours).
  final int done;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Étape $done sur $total',
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            for (var i = 0; i < total; i++) ...[
              if (i > 0) const SizedBox(width: AppDimens.space6),
              Expanded(
                child: AnimatedContainer(
                  duration: AppMotion.standard,
                  height: AppDimens.stepBarHeight,
                  decoration: AppShapes.box(
                    color: i < done ? p.selected : p.line,
                    radius: AppDimens.stepBarHeight / 2,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
