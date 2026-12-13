/// Où commence l'application au démarrage.
enum StartPoint {
  /// Appareil neuf : inscrire ou rejoindre un établissement.
  welcome,

  /// Mot de passe nécessaire.
  signIn,

  /// Session verrouillée : verrou du téléphone.
  unlock,

  /// Session encore ouverte.
  home,
}
