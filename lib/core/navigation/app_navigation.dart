import '../enums/enums.dart';
import '../routes/app_routes.dart';
import '../session/session.dart';
import '../widgets/icons/app_icon.dart';
import '../widgets/layout/app_shell.dart';
import '../widgets/navigation/app_side_nav.dart';
import '../widgets/navigation/nav_destination.dart';

/// Entrées de navigation selon l'espace de travail de la personne connectée.
///
/// L'identifiant de chaque entrée est la route de l'écran.
abstract final class AppNavigation {
  /// Écrans principaux : la navigation y est visible sur téléphone et
  /// tablette.
  static const roots = {
    AppRoutes.home,
    AppRoutes.ward,
    AppRoutes.patients,
    AppRoutes.handover,
    AppRoutes.lab,
    AppRoutes.alerts,
    AppRoutes.users,
    AppRoutes.audit,
    AppRoutes.settings,
    AppRoutes.sync,
  };

  static NavigationSet of(Session session) {
    final alerts = session.alertCount > 0 ? session.alertCount : null;
    final queue = session.queueCount > 0 ? session.queueCount : null;
    NavDestination d(String id, AppIcons icon, String label, [int? badge]) =>
        NavDestination(id: id, icon: icon, label: label, badge: badge);
    final home = d(AppRoutes.home, AppIcons.home, 'Accueil');
    final alert = d(AppRoutes.alerts, AppIcons.bell, 'Alertes', alerts);
    final phone = switch (session.workspace) {
      WorkspaceKind.care => [
        home,
        d(AppRoutes.ward, AppIcons.bed, 'Lits'),
        d(AppRoutes.handover, AppIcons.handover, 'Transmissions'),
        alert,
      ],
      WorkspaceKind.lab => [
        home,
        d(AppRoutes.lab, AppIcons.lab, 'File', queue),
        alert,
      ],
      WorkspaceKind.direction => [
        home,
        d(AppRoutes.ward, AppIcons.bed, 'Lits'),
        d(AppRoutes.users, AppIcons.users, 'Personnel'),
        alert,
      ],
    };
    return NavigationSet(
      phone: phone,
      tablet: [
        home,
        d(AppRoutes.ward, AppIcons.bed, 'Lits'),
        d(AppRoutes.patients, AppIcons.user, 'Patients'),
        d(AppRoutes.handover, AppIcons.handover, 'Transmissions'),
        d(AppRoutes.lab, AppIcons.lab, 'Labo', queue),
        alert,
      ],
      desktop: [
        NavGroup(
          label: 'Soins',
          items: [
            home,
            d(AppRoutes.ward, AppIcons.bed, 'Plan des lits'),
            d(AppRoutes.patients, AppIcons.user, 'Patients'),
            d(AppRoutes.handover, AppIcons.handover, 'Transmissions'),
            d(AppRoutes.lab, AppIcons.lab, 'Laboratoire', queue),
            alert,
          ],
        ),
        NavGroup(
          label: 'Établissement',
          items: [
            d(AppRoutes.users, AppIcons.users, 'Personnel'),
            d(AppRoutes.audit, AppIcons.history, 'Historique'),
            d(AppRoutes.settings, AppIcons.settings, 'Paramètres'),
          ],
        ),
        NavGroup(items: [d(AppRoutes.sync, AppIcons.sync, 'Synchronisation')]),
      ],
      user: SideNavUser(
        initials: session.initials,
        name: session.fullName,
        role: session.roleLabel,
      ),
    );
  }

  /// Entrée sélectionnée pour l'adresse [location] (« /ward/rooms » → « /ward »).
  static String selectedFor(String location) {
    final segments = Uri.parse(location).pathSegments;
    return segments.isEmpty ? AppRoutes.home : '/${segments.first}';
  }
}
