import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Ton d'un carré d'icône.
enum IconBoxTone {
  /// Bleu ciel, icône blanche (grandes cartes de choix).
  brand,

  /// Bleu très clair, icône bleu marine (options, réglages).
  tint,

  /// Rose clair, icône rouge (alerte).
  alert,

  /// Blanc, icône bleu marine.
  surface,

  /// Rouge plein, icône blanche (urgence qui menace un patient).
  urgent,
}

/// Carré aux coins squircle contenant une icône.
class IconBox extends StatelessWidget {
  const IconBox(
    this.icon, {
    super.key,
    this.size = AppDimens.iconBox,
    this.iconSize = AppDimens.icon,
    this.tone = IconBoxTone.tint,
    this.radius = AppDimens.radiusMd,
  });

  final AppIcons icon;
  final double size;
  final double iconSize;
  final IconBoxTone tone;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (bg, fg) = switch (tone) {
      IconBoxTone.brand => (p.brand, p.onDark),
      IconBoxTone.tint => (p.surfaceTint, p.ink),
      IconBoxTone.alert => (p.urgentTint, p.urgent),
      IconBoxTone.surface => (p.surface, p.ink),
      IconBoxTone.urgent => (p.urgent, p.onPriorityUrgent),
    };
    return Container(
      width: size,
      height: size,
      decoration: AppShapes.box(color: bg, radius: radius),
      alignment: Alignment.center,
      child: AppIcon(icon, size: iconSize, color: fg),
    );
  }
}
