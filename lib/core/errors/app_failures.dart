import 'failure.dart';

/// Échecs métier, avec un message à afficher tel quel (en français).

/// Saisie incomplète ou incorrecte.
class ValidationFailure extends Failure {
  const ValidationFailure(this.text);

  /// Texte à afficher.
  final String text;

  @override
  String get message => text;

  @override
  List<Object?> get props => [text];
}

/// Le compte connecté n'a pas le droit de faire cette action.
class PermissionFailure extends Failure {
  const PermissionFailure([
    this.text = "Votre rôle ne permet pas de faire cette action.",
  ]);

  /// Texte à afficher.
  final String text;

  @override
  String get message => text;

  @override
  List<Object?> get props => [text];
}

/// Identifiant, mot de passe ou code d'activation incorrect.
class CredentialsFailure extends Failure {
  const CredentialsFailure(this.text, {this.remainingAttempts});

  /// Texte à afficher.
  final String text;

  @override
  String get message => text;

  /// Essais restants avant la destruction de la clé, si on le sait.
  final int? remainingAttempts;

  @override
  List<Object?> get props => [text, remainingAttempts];
}

/// Le compte est désactivé, ou l'appareil a été révoqué.
class AccessRevokedFailure extends Failure {
  const AccessRevokedFailure(this.text);

  /// Texte à afficher.
  final String text;

  @override
  String get message => text;

  @override
  List<Object?> get props => [text];
}

/// Trop d'erreurs : les données de l'appareil ont été effacées.
class DeviceWipedFailure extends Failure {
  const DeviceWipedFailure();

  @override
  String get message =>
      "Trop d'erreurs de mot de passe. Les données de cet appareil ont été "
      'effacées : reconnectez-vous pour les récupérer.';

  @override
  List<Object?> get props => [];
}

/// Le téléphone n'a pas de verrou d'écran, ou le déverrouillage a échoué.
class DeviceLockFailure extends Failure {
  const DeviceLockFailure(this.text);

  /// Texte à afficher.
  final String text;

  @override
  String get message => text;

  @override
  List<Object?> get props => [text];
}

/// Erreur imprévue de la base locale.
class StorageFailure extends Failure {
  const StorageFailure([
    this.text = "Impossible de lire ou d'écrire les données de l'appareil.",
  ]);

  /// Texte à afficher.
  final String text;

  @override
  String get message => text;

  @override
  List<Object?> get props => [text];
}
