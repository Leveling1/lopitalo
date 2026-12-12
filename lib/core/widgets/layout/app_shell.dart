import 'package:flutter/material.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_fab.dart';
import '../navigation/app_bottom_nav.dart';
import '../navigation/app_nav_rail.dart';
import '../navigation/app_side_nav.dart';
import '../navigation/nav_destination.dart';
import 'app_layout.dart';

/// Entrées de navigation pour chaque taille d'écran.
class NavigationSet {
  const NavigationSet({
    required this.phone,
    required this.tablet,
    required this.desktop,
    required this.user,
  });

  /// Barre du bas du téléphone.
  final List<NavDestination> phone;

  /// Barre du bas (portrait) ou rail (paysage) de la tablette.
  final List<NavDestination> tablet;

  /// Menu latéral de l'ordinateur.
  final List<NavGroup> desktop;
  final SideNavUser user;
}

/// Coque des écrans principaux : place la navigation selon la taille d'écran.
///
/// - téléphone : barre du bas ;
/// - tablette en portrait : barre du bas, bouton flottant au-dessus ;
/// - tablette en paysage : rail à gauche, bouton flottant dans le rail ;
/// - ordinateur : menu latéral à gauche.
///
/// [child] contient la barre du haut et le contenu de l'écran.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigation,
    required this.selectedId,
    required this.onSelected,
    required this.child,
    this.fab,
    this.tabletFab,
    this.onUserTap,
  });

  final NavigationSet navigation;
  final String selectedId;
  final ValueChanged<NavDestination> onSelected;
  final Widget child;

  /// Bouton flottant du téléphone.
  final AppFab? fab;

  /// Bouton flottant de la tablette (souvent une icône seule).
  final AppFab? tabletFab;
  final VoidCallback? onUserTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final layout = AppLayout.of(context);
    switch (layout) {
      case AppLayout.phone:
        return Scaffold(
          backgroundColor: p.background,
          body: _WithFab(fab: fab, right: AppDimens.space16, child: child),
          bottomNavigationBar: AppBottomNav(
            items: navigation.phone,
            selectedId: selectedId,
            onSelected: onSelected,
          ),
        );
      case AppLayout.tablet:
        if (AppLayout.tabletNavAtBottom(context)) {
          return Scaffold(
            backgroundColor: p.background,
            body: _WithFab(
              fab: tabletFab ?? fab,
              right: AppDimens.space24,
              child: child,
            ),
            bottomNavigationBar: AppBottomNav(
              items: navigation.tablet,
              selectedId: selectedId,
              onSelected: onSelected,
              tablet: true,
            ),
          );
        }
        return Scaffold(
          backgroundColor: p.background,
          body: Row(
            children: [
              AppNavRail(
                items: navigation.tablet,
                selectedId: selectedId,
                onSelected: onSelected,
                fab: tabletFab ?? fab,
              ),
              Expanded(child: child),
            ],
          ),
        );
      case AppLayout.desktop:
        return Scaffold(
          backgroundColor: p.background,
          body: Row(
            children: [
              AppSideNav(
                groups: navigation.desktop,
                selectedId: selectedId,
                onSelected: onSelected,
                user: navigation.user,
                onUserTap: onUserTap,
              ),
              Expanded(child: child),
            ],
          ),
        );
    }
  }
}

class _WithFab extends StatelessWidget {
  const _WithFab({required this.fab, required this.right, required this.child});

  final AppFab? fab;
  final double right;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (fab == null) return child;
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(right: right, bottom: AppDimens.space16, child: fab!),
      ],
    );
  }
}

/// Écran secondaire ou de saisie : barre du haut, contenu, pied fixé.
///
/// Fond blanc ; s'adapte au clavier.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.body,
    this.topBar,
    this.footer,
    this.background,
  });

  final PreferredSizeWidget? topBar;
  final Widget body;
  final Widget? footer;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background ?? context.palette.background,
      appBar: topBar,
      body: SafeArea(top: topBar == null, bottom: footer == null, child: body),
      bottomNavigationBar: footer,
    );
  }
}
