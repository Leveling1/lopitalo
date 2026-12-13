import 'app_data_refresh.dart';
import 'package:flutter/material.dart';

import '../../routes/page_location.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_fab.dart';
import '../navigation/app_nav_rail.dart';
import '../navigation/app_side_nav.dart';
import '../navigation/app_top_bar.dart';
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

/// Coque des écrans principaux : navigation persistante à gauche.
///
/// - tablette en paysage : rail à gauche, bouton flottant dans le rail ;
/// - ordinateur : menu latéral à gauche.
///
/// Sur téléphone et tablette en portrait, la barre du bas n'est pas ici :
/// chaque page la place dans son `Scaffold` (voir [AppPage] et
/// [AppNavScope]). [child] contient les pages, chacune avec son `Scaffold`.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigation,
    required this.selectedId,
    required this.onSelected,
    required this.child,
    this.railFab,
    this.onUserTap,
  });

  final NavigationSet navigation;
  final String selectedId;
  final ValueChanged<NavDestination> onSelected;
  final Widget child;

  /// Bouton flottant du rail de la tablette (souvent une icône seule).
  final AppFab? railFab;
  final VoidCallback? onUserTap;

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final Widget side;
    switch (layout) {
      case AppLayout.desktop:
        side = AppSideNav(
          groups: navigation.desktop,
          selectedId: selectedId,
          onSelected: onSelected,
          user: navigation.user,
          onUserTap: onUserTap,
        );
      case AppLayout.tablet when !AppLayout.tabletNavAtBottom(context):
        side = AppNavRail(
          items: navigation.tablet,
          selectedId: selectedId,
          onSelected: onSelected,
          fab: railFab,
        );
      default:
        return child;
    }
    return Scaffold(
      backgroundColor: context.palette.background,
      body: Row(
        children: [
          side,
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Donne aux pages la barre du bas et le bouton flottant de leur route.
///
/// Fourni par la coque de l'application ; lu par [AppPage] quand
/// `navigation` est vrai.
class AppNavScope extends InheritedWidget {
  const AppNavScope({
    super.key,
    required this.bottomBar,
    required this.fab,
    required super.child,
  });

  /// Barre du bas de la page de chemin donné (ou rien).
  final Widget? Function(BuildContext context, String path) bottomBar;

  /// Bouton flottant de la page de chemin donné (ou rien).
  final Widget? Function(BuildContext context, String path) fab;

  static AppNavScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppNavScope>();

  @override
  bool updateShouldNotify(AppNavScope oldWidget) =>
      bottomBar != oldWidget.bottomBar || fab != oldWidget.fab;
}

/// Structure de toutes les pages : un `Scaffold`.
///
/// - `appBar` : [topBar] (une `AppBar` : `AppTopBar`, `MainTopBar`…), ou à
///   défaut [AppStatusBar], qui règle les barres du système ;
/// - `body` : le contenu ;
/// - `bottomNavigationBar` : [footer], ou la barre du bas de l'application
///   si [navigation] est vrai (écran principal) ;
/// - `floatingActionButton` : [fab], ou celui de l'écran principal.
///
/// Fond blanc ; s'adapte au clavier.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.body,
    this.topBar,
    this.footer,
    this.background,
    this.fab,
    this.navigation = false,
    this.refreshable,
  });

  final PreferredSizeWidget? topBar;
  final Widget body;
  final Widget? footer;
  final Color? background;
  final Widget? fab;

  /// Écran principal : affiche la barre du bas et le bouton flottant prévus
  /// pour sa route.
  final bool navigation;

  /// Les formulaires avec pied de page préservent leur saisie en cours.
  final bool? refreshable;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? context.palette.background;
    final scope = navigation ? AppNavScope.maybeOf(context) : null;
    final path = scope == null ? null : context.pageUri.path;
    final bottom =
        footer ?? (path == null ? null : scope!.bottomBar(context, path));
    return Scaffold(
      backgroundColor: bg,
      appBar: topBar ?? AppStatusBar(background: bg),
      body: SafeArea(
        top: false,
        bottom: bottom == null,
        child: (refreshable ?? (navigation || footer == null))
            ? AppDataRefresh(child: body)
            : body,
      ),
      bottomNavigationBar: bottom,
      floatingActionButton:
          fab ?? (path == null ? null : scope!.fab(context, path)),
    );
  }
}
