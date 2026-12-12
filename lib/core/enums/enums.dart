/// Ton d'un niveau de priorité.
///
/// Les niveaux eux-mêmes (nom, délai d'alarme, ordre) sont définis par chaque
/// établissement ; le ton dit seulement comment les afficher : gris, jaune ou
/// rouge, toujours avec le nom écrit.
enum PriorityTone { standard, watch, urgent }

/// État d'un compte ou d'un appareil.
enum StatusTone { active, pending, inactive }

/// Espace de travail affiché après la connexion (accueil et navigation).
enum WorkspaceKind {
  /// Soignant : médecin, infirmier…
  care,

  /// Laboratoire.
  lab,

  /// Direction, administrateur.
  direction,
}

/// Avancement d'un chargement.
enum LoadStatus { initial, loading, success, failure }
