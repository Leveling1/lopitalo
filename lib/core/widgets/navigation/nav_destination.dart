import '../icons/app_icons.dart';

/// Une entrée de navigation : onglet du bas, rail ou menu latéral.
class NavDestination {
  const NavDestination({
    required this.id,
    required this.icon,
    required this.label,
    this.badge,
  });

  /// Identifiant stable (le chemin de l'écran), pour savoir quel onglet est
  /// actif quel que soit son libellé.
  final String id;
  final AppIcons icon;
  final String label;
  final int? badge;
}

/// Un groupe du menu latéral (« Soins », « Établissement »…).
class NavGroup {
  const NavGroup({this.label, required this.items});

  /// Titre du groupe ; sans titre, un simple espace le sépare du précédent.
  final String? label;
  final List<NavDestination> items;
}
