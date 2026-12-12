import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../data/app_avatar.dart';
import '../data/app_badge.dart';
import '../icons/app_icon.dart';
import '../lopitalo_name.dart';
import 'nav_destination.dart';

/// Personne affichée en bas du menu latéral.
class SideNavUser {
  const SideNavUser({
    required this.initials,
    required this.name,
    required this.role,
  });

  final String initials;
  final String name;
  final String role;
}

/// Menu latéral de l'ordinateur : nom de l'application, groupes d'entrées,
/// personne connectée en bas.
class AppSideNav extends StatelessWidget {
  const AppSideNav({
    super.key,
    required this.groups,
    required this.selectedId,
    required this.onSelected,
    required this.user,
    this.onUserTap,
  });

  final List<NavGroup> groups;
  final String selectedId;
  final ValueChanged<NavDestination> onSelected;
  final SideNavUser user;
  final VoidCallback? onUserTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Container(
      width: AppDimens.sideNavWidth,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          right: BorderSide(color: p.line, width: AppDimens.borderThin),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppDimens.space12,
        AppDimens.space24,
        AppDimens.space12,
        AppDimens.space16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space12,
              AppDimens.space0,
              AppDimens.space12,
              AppDimens.space20,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: LopitaloName(
                style: t.headlineMedium.copyWith(color: p.ink),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final g in groups) ...[
                    if (g.label != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimens.space12,
                          AppDimens.space18,
                          AppDimens.space12,
                          AppDimens.space6,
                        ),
                        child: Text(g.label!, style: t.sideNavGroup),
                      )
                    else
                      const SizedBox(height: AppDimens.space12),
                    for (final item in g.items)
                      Padding(
                        padding: const EdgeInsets.only(top: AppDimens.space2),
                        child: SideNavItem(
                          item: item,
                          active: item.id == selectedId,
                          onTap: () => onSelected(item),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          _SideNavUserCard(user: user, onTap: onUserTap),
        ],
      ),
    );
  }
}

/// Entrée d'un menu latéral : icône, libellé, pastille ; fond bleu clair
/// quand elle est choisie.
class SideNavItem extends StatelessWidget {
  const SideNavItem({
    super.key,
    required this.item,
    required this.active,
    required this.onTap,
    this.outlineInactive = true,
  });

  final NavDestination item;
  final bool active;
  final VoidCallback onTap;

  /// Icône en contour quand l'entrée n'est pas choisie (navigation).
  final bool outlineInactive;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      selected: active,
      semanticLabel: item.label,
      builder: (context, pressed) => Container(
        height: AppDimens.sideNavItemHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.space12),
        decoration: AppShapes.box(
          color: active
              ? p.activeNavItem
              : pressed
              ? p.surfaceTint
              : p.transparent,
        ),
        child: Row(
          children: [
            AppIcon(
              item.icon,
              outline: outlineInactive && !active,
              color: p.ink,
            ),
            const SizedBox(width: AppDimens.space12),
            Expanded(
              child: Text(
                item.label,
                style: active
                    ? context.text.sideNavActive
                    : context.text.sideNav,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (item.badge != null) AppBadge(item.badge!),
          ],
        ),
      ),
    );
  }
}

class _SideNavUserCard extends StatelessWidget {
  const _SideNavUserCard({required this.user, this.onTap});

  final SideNavUser user;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Pressable(
      onTap: onTap ?? () {},
      semanticLabel: 'Mon compte',
      builder: (context, pressed) => Container(
        padding: const EdgeInsets.all(AppDimens.space12),
        decoration: AppShapes.box(
          color: pressed ? p.surfaceTint : p.surface,
          borderColor: p.line,
        ),
        child: Row(
          children: [
            AppAvatar(initials: user.initials),
            const SizedBox(width: AppDimens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: t.sideNavUser,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(user.role, style: t.caption),
                ],
              ),
            ),
            const SizedBox(width: AppDimens.space12),
            AppIcon(AppIcons.chevronDown, color: p.inkSecondary),
          ],
        ),
      ),
    );
  }
}
