import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Pastille de compteur : chiffre blanc sur orange.
class AppBadge extends StatelessWidget {
  const AppBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minWidth: AppDimens.badgeSize,
        minHeight: AppDimens.badgeSize,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space6),
      decoration: AppShapes.box(
        color: context.palette.badge,
        radius: AppDimens.badgeSize / 2,
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: context.text.badge.copyWith(color: context.palette.onBadge),
        textAlign: TextAlign.center,
      ),
    );
  }
}
