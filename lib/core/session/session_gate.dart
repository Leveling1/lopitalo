/// Verrouillage et fermeture de la session, fournis par la feature `auth`
/// (le cœur de l'application ne connaît pas ses détails).
abstract class SessionGate {
  /// Une session vient de s'ouvrir : les données sont à relire.
  Future<void> opened();

  /// Affiche un autre service.
  Future<void> selectService(String service);

  /// Verrouille : le verrou du téléphone rouvrira la session.
  Future<void> lock();

  /// Ferme la session : le mot de passe sera redemandé.
  Future<void> signOut();

  /// L'application passe en arrière-plan.
  Future<void> paused();

  /// L'application revient : `true` si le délai de verrouillage est passé et
  /// que la session vient d'être verrouillée.
  Future<bool> resumed();
}
