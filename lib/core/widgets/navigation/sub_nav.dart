import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import 'app_side_nav.dart';
import 'nav_destination.dart';

/// Sous-menu d'une rubrique (ordinateur) : groupes titrés d'entrées, à
/// gauche du contenu.
class SubNav extends StatelessWidget {
  const SubNav({
    super.key,
    required this.groups,
    required this.selectedId,
    required this.onSelected,
    this.width = AppDimens.subNavWidth,
  });

  final List<NavGroup> groups;
  final String selectedId;
  final ValueChanged<NavDestination> onSelected;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: width,
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: p.line, width: AppDimens.borderThin),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space12,
          vertical: AppDimens.space16,
        ),
        children: [
          for (final g in groups) ...[
            if (g.label != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.space12,
                  AppDimens.space16,
                  AppDimens.space12,
                  AppDimens.space6,
                ),
                child: Text(g.label!, style: context.text.captionBold),
              ),
            for (final item in g.items)
              Padding(
                padding: const EdgeInsets.only(top: AppDimens.space2),
                child: SideNavItem(
                  item: item,
                  active: item.id == selectedId,
                  outlineInactive: false,
                  onTap: () => onSelected(item),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
