import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../enums/enums.dart';
import '../navigation/app_navigation.dart';
import '../session/session.dart';
import '../session/session_cubit.dart';
import '../themes/app_theme.dart';
import '../widgets/buttons/app_fab.dart';
import '../widgets/icons/app_icon.dart';
import '../widgets/layout/app_layout.dart';
import '../widgets/layout/app_shell.dart';
import '../widgets/overlays/account_sheet.dart';
import 'app_routes.dart';

/// Coque des écrans de l'application une fois connecté.
///
/// Sur téléphone et tablette, la navigation n'apparaît que sur les écrans
/// principaux (sur téléphone : ceux de la barre du bas) ; un écran
/// secondaire (flèche de retour) occupe tout l'écran.
/// Sur ordinateur, le menu latéral reste toujours visible.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, Session?>(
      builder: (context, session) {
        if (session == null) return child;
        final selected = AppNavigation.selectedFor(location);
        final path = Uri.parse(location).path;
        final navigation = AppNavigation.of(session);
        final layout = AppLayout.of(context);
        // Téléphone : la barre du bas ne sert que sur ses propres onglets ;
        // les autres écrans principaux (synchronisation…) ont une flèche.
        final withNav = switch (layout) {
          AppLayout.desktop => true,
          AppLayout.tablet => AppNavigation.roots.contains(path),
          AppLayout.phone => navigation.phone.any((d) => d.id == path),
        };
        if (!withNav) {
          // Écran principal ouvert hors de la barre du bas (téléphone) :
          // même page blanche, sans navigation.
          return AppNavigation.roots.contains(path)
              ? Scaffold(
                  backgroundColor: context.palette.background,
                  body: child,
                )
              : child;
        }
        final admit =
            session.workspace == WorkspaceKind.care &&
                (selected == AppRoutes.home || selected == AppRoutes.ward)
            ? AppFab(
                icon: AppIcons.add,
                semanticLabel: 'Admettre un patient',
                onPressed: () => context.push(AppRoutes.admission),
              )
            : null;
        return AppShell(
          navigation: navigation,
          selectedId: selected,
          onSelected: (d) => context.go(d.id),
          tabletFab: admit,
          onUserTap: () => AccountSheet.show(context),
          child: child,
        );
      },
    );
  }
}
