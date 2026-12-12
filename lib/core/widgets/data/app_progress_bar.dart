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
    const radius = AppDimens.progressBarHeight / 2;
    return Container(
      height: AppDimens.progressBarHeight,
      decoration: AppShapes.box(color: p.line, radius: radius),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: AppMotion.page,
        builder: (context, v, _) => FractionallySizedBox(
          widthFactor: v,
          heightFactor: 1,
          child: DecoratedBox(
            decoration: AppShapes.box(color: p.selected, radius: radius),
          ),
        ),
      ),
    );
  }
}
