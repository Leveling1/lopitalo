import 'package:flutter/widgets.dart';

import '../../enums/enums.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Carré de la couleur d'un niveau de priorité.
class ToneSwatch extends StatelessWidget {
  const ToneSwatch({
    super.key,
    required this.tone,
    this.size = AppDimens.colorSwatch,
  });

  final PriorityTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = switch (tone) {
      PriorityTone.standard => p.priorityStandard,
      PriorityTone.watch => p.priorityWatch,
      PriorityTone.urgent => p.priorityUrgent,
    };
    return Container(
      width: size,
      height: size,
      decoration: AppShapes.box(color: color, radius: AppDimens.radiusSm),
    );
  }
}
