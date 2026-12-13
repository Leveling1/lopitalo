import '../access/app_access.dart';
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
    AppRoutes.services,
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

  /// Onglets de la barre du bas : quatre au plus.
  static const maxBarItems = 4;

  /// Entrées visibles d'après les droits de la session : un écran que la
  /// personne ne peut pas ouvrir n'apparaît pas (`AccessRules.routes`).
  static NavigationSet of(Session session) {
    final queue = session.queueCount > 0 ? session.queueCount : null;
    bool open(NavDestination d) => session.access.allowsRoute(d.id);
    NavDestination d(String id, AppIcons icon, String label, [int? badge]) =>
        NavDestination(id: id, icon: icon, label: label, badge: badge);
    final home = d(AppRoutes.home, AppIcons.home, 'Accueil');
    final services = d(AppRoutes.services, AppIcons.hospital, 'Services');
    final users = d(AppRoutes.users, AppIcons.users, 'Personnel');
    final patients = d(AppRoutes.patients, AppIcons.user, 'Patients');
    final lab = d(AppRoutes.lab, AppIcons.lab, 'Laboratoire', queue);
    // Le laboratoire n'a un onglet que pour qui saisit les résultats ; les
    // soignants suivent les examens depuis la fiche du patient.
    final primary = [
      home,
      services,
      users,
      patients,
      if (session.allows(AppAction.enterLabResult)) lab,
    ].where(open).take(maxBarItems).toList();
    List<NavGroup> groups(List<NavGroup> all) => [
      for (final g in all)
        if (g.items.any(open))
          NavGroup(label: g.label, items: g.items.where(open).toList()),
    ];
    return NavigationSet(
      phone: primary,
      tablet: primary,
      desktop: groups([
        NavGroup(
          label: 'Soins',
          items: [
            home,
            services,
            patients,
            d(AppRoutes.handover, AppIcons.handover, 'Transmissions'),
            lab,
          ],
        ),
        NavGroup(
          label: 'Établissement',
          items: [
            users,
            d(AppRoutes.audit, AppIcons.history, 'Historique'),
            d(AppRoutes.settings, AppIcons.settings, 'Paramètres'),
          ],
        ),
        NavGroup(items: [d(AppRoutes.sync, AppIcons.sync, 'Synchronisation')]),
      ]),
      user: SideNavUser(
        initials: session.initials,
        name: session.fullName,
        role: session.roleLabel,
      ),
    );
  }

  /// Entrée sélectionnée pour [location] (« /ward/rooms » → « /services »).
  static String selectedFor(String location) {
    final segments = Uri.parse(location).pathSegments;
    if (segments.isNotEmpty && segments.first == 'ward')
      return AppRoutes.services;
    return segments.isEmpty ? AppRoutes.home : '/${segments.first}';
  }
}
