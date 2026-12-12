import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Barre de progression (échange de données) : seule jauge de l'application,
/// toujours accompagnée du nombre d'éléments en chiffres.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({super.key, required this.value});

  /// Avancement entre 0 et 1.
  final double value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimens.progressBarHeight / 2),
      child: Container(
        height: AppDimens.progressBarHeight,
        color: p.line,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1)),
          duration: AppMotion.page,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.selected,
                borderRadius: BorderRadius.circular(
                  AppDimens.progressBarHeight / 2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
