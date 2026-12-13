import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../access/app_access.dart';
import '../enums/enums.dart';
import '../navigation/app_navigation.dart';
import '../session/session.dart';
import '../session/session_cubit.dart';
import '../themes/app_diemens.dart';
import '../widgets/navigation/app_bottom_nav.dart';
import '../widgets/navigation/nav_destination.dart';
import '../widgets/buttons/app_fab.dart';
import '../widgets/icons/app_icon.dart';
import '../widgets/layout/app_layout.dart';
import '../widgets/layout/app_shell.dart';
import '../widgets/overlays/account_sheet.dart';
import 'app_routes.dart';

/// Coque des écrans de l'application une fois connecté.
///
/// Chaque page a son propre `Scaffold` (`AppPage`) :
/// - téléphone : la barre du bas est dans le `Scaffold` des écrans de la
///   barre du bas ; un autre écran (flèche de retour) occupe tout l'écran ;
/// - tablette en portrait : barre du bas dans le `Scaffold` des écrans
///   principaux ;
/// - tablette en paysage et ordinateur : rail ou menu latéral à gauche,
///   toujours visibles, placés ici autour des pages.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, Session?>(
      builder: (context, session) {
        if (session == null) return child;
        final navigation = AppNavigation.of(session);
        final path = Uri.parse(location).path;
        final layout = AppLayout.of(context);
        // Tablette en paysage : rail seulement sur les écrans principaux.
        final sideNav = layout.isDesktop || AppNavigation.roots.contains(path);
        return AppNavScope(
          bottomBar: (context, path) => _bottomBar(context, navigation, path),
          fab: (context, path) => _admitFab(context, session, path),
          child: sideNav
              ? AppShell(
                  navigation: navigation,
                  selectedId: AppNavigation.selectedFor(location),
                  onSelected: (d) => context.go(d.id),
                  railFab: _admitFor(context, session, path),
                  onUserTap: () => AccountSheet.show(context),
                  child: child,
                )
              : child,
        );
      },
    );
  }

  /// Barre du bas d'une page : téléphone, sur les écrans de la barre ;
  /// tablette en portrait, sur les écrans principaux.
  static Widget? _bottomBar(
    BuildContext context,
    NavigationSet navigation,
    String path,
  ) {
    final layout = AppLayout.of(context);
    final List<NavDestination> items;
    if (layout.isPhone &&
        navigation.phone.any((d) => d.id == AppNavigation.selectedFor(path))) {
      items = navigation.phone;
    } else if (layout.isTablet &&
        AppLayout.tabletNavAtBottom(context) &&
        AppNavigation.roots.contains(path)) {
      items = navigation.tablet;
    } else {
      return null;
    }
    return AppBottomNav(
      items: items,
      selectedId: AppNavigation.selectedFor(path),
      onSelected: (d) => context.go(d.id),
      tablet: layout.isTablet,
    );
  }

  /// « Admettre un patient » : accueil et plan des lits des soignants qui
  /// ont le droit d'admettre.
  static AppFab? _admitFor(BuildContext context, Session session, String path) {
    final selected = AppNavigation.selectedFor(path);
    if (session.workspace != WorkspaceKind.care ||
        !session.allows(AppAction.admitPatient) ||
        (selected != AppRoutes.home && path != AppRoutes.ward)) {
      return null;
    }
    return AppFab(
      icon: AppIcons.add,
      semanticLabel: 'Admettre un patient',
      onPressed: () => context.push(AppRoutes.admission),
    );
  }

  /// Bouton flottant d'une page, quand la barre du bas est affichée.
  static Widget? _admitFab(BuildContext context, Session session, String path) {
    if (_bottomBar(context, AppNavigation.of(session), path) == null) {
      return null;
    }
    final fab = _admitFor(context, session, path);
    if (fab == null || !AppLayout.of(context).isTablet) return fab;
    // Tablette : un peu plus loin du bord, comme sur la maquette.
    return Padding(
      padding: const EdgeInsets.only(
        right: AppDimens.space24 - kFloatingActionButtonMargin,
      ),
      child: fab,
    );
  }
}
