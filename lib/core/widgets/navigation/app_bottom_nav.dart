import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import 'nav_destination.dart';
import 'nav_item_icon.dart';

/// Barre de navigation du bas, fixée et pleine largeur.
///
/// Onglet actif : icône pleine et libellé en bleu ciel, trait bleu ciel collé
/// en bas. Onglets inactifs : icône en contour, libellé gris.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelected,
    this.tablet = false,
  });

  final List<NavDestination> items;
  final String selectedId;
  final ValueChanged<NavDestination> onSelected;

  /// Tablette en portrait : un peu plus haute, marges plus larges.
  final bool tablet;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          top: BorderSide(color: p.line, width: AppDimens.borderThin),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: tablet
              ? AppDimens.bottomNavHeightTablet
              : AppDimens.bottomNavHeight,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: tablet ? AppDimens.space8 : AppDimens.space4,
            ),
            child: Row(
              children: [
                for (final item in items)
                  Expanded(
                    child: _BottomNavItem(
                      item: item,
                      active: item.id == selectedId,
                      onTap: () => onSelected(item),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final NavDestination item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = active ? p.brand : p.navInactive;
    return Pressable(
      onTap: onTap,
      selected: active,
      semanticLabel: item.label,
      builder: (context, _) => Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              NavItemIcon(
                icon: item.icon,
                active: active,
                color: color,
                badge: item.badge,
              ),
              const SizedBox(height: AppDimens.space2),
              Text(
                item.label,
                style: active
                    ? context.text.navLabelActive
                    : context.text.navLabel,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
              ),
            ],
          ),
          Positioned(
            bottom: AppDimens.space0,
            child: AnimatedOpacity(
              opacity: active ? 1 : 0,
              duration: AppMotion.standard,
              child: Container(
                width: AppDimens.navIndicatorWidth,
                height: AppDimens.navIndicatorHeight,
                decoration: ShapeDecoration(
                  color: p.brand,
                  shape: AppShapes.squircleOnly(
                    const BorderRadius.vertical(
                      top: Radius.circular(AppDimens.navIndicatorHeight),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
