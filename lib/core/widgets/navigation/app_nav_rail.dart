import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_fab.dart';
import '../lopitalo_logo.dart';
import 'nav_destination.dart';
import 'nav_item_icon.dart';

/// Rail de navigation à gauche, pour la tablette en paysage.
///
/// Même règle que la barre du bas : onglet actif en bleu ciel, icône pleine.
class AppNavRail extends StatelessWidget {
  const AppNavRail({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelected,
    this.fab,
  });

  final List<NavDestination> items;
  final String selectedId;
  final ValueChanged<NavDestination> onSelected;

  /// Action principale de l'écran, placée sous le logo.
  final AppFab? fab;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          right: BorderSide(color: p.line, width: AppDimens.borderThin),
        ),
      ),
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: AppDimens.railWidth,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AppDimens.space16),
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: AppDimens.space4),
                  child: LopitaloLogo(size: AppDimens.avatar),
                ),
                if (fab != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.space0,
                      AppDimens.space18,
                      AppDimens.space0,
                      AppDimens.space10,
                    ),
                    child: fab,
                  ),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(top: AppDimens.space14),
                    child: _RailItem(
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

class _RailItem extends StatelessWidget {
  const _RailItem({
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
    return Pressable(
      onTap: onTap,
      selected: active,
      semanticLabel: item.label,
      builder: (context, _) => SizedBox(
        width: AppDimens.railItemWidth,
        child: Column(
          children: [
            NavItemIcon(
              icon: item.icon,
              active: active,
              color: active ? p.brand : p.navInactive,
              badge: item.badge,
            ),
            const SizedBox(height: AppDimens.space4),
            Text(
              item.label,
              style: active
                  ? context.text.navLabelActive
                  : context.text.navLabel,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
