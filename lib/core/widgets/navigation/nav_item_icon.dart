import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../data/app_badge.dart';
import '../icons/app_icon.dart';

/// Icône d'un onglet : pleine si actif, en contour sinon, avec sa pastille.
class NavItemIcon extends StatelessWidget {
  const NavItemIcon({
    super.key,
    required this.icon,
    required this.active,
    required this.color,
    this.badge,
  });

  final AppIcons icon;
  final bool active;
  final Color color;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppDimens.navIconBoxWidth,
      height: AppDimens.navIconBoxHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AppIcon(icon, outline: !active, color: color),
          if (badge != null)
            Positioned(
              top: -AppDimens.space6,
              left: AppDimens.space36 + AppDimens.space2,
              child: AppBadge(badge!),
            ),
        ],
      ),
    );
  }
}
