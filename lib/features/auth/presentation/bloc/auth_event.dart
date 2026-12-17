part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class AuthRequested extends AuthEvent {
  const AuthRequested();
}

/// Démarrage : où envoyer la personne.
final class AuthStartRequested extends AuthEvent {
  const AuthStartRequested();
}

/// Code de l'établissement en cours de saisie (connexion du personnel).
final class AuthEstablishmentCodeChanged extends AuthEvent {
  const AuthEstablishmentCodeChanged(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

/// Connexion. [establishmentCode] : personnel ; `null` : créateur.
final class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested(
    this.identifier,
    this.password, {
    this.establishmentCode,
  });

  final String identifier;
  final String password;
  final String? establishmentCode;

  @override
  List<Object?> get props => [identifier, password, establishmentCode];

  /// Jamais de mot de passe dans un journal ou un message d'erreur.
  @override
  bool get stringify => false;
}

/// Code d'activation saisi.
final class AuthInviteSubmitted extends AuthEvent {
  const AuthInviteSubmitted(this.code);

  final String code;

  @override
  List<Object?> get props => [code];

  @override
  bool get stringify => false;
}

/// Le nouveau mot de passe change : règles à revoir.
final class AuthNewPasswordChanged extends AuthEvent {
  const AuthNewPasswordChanged(this.password);

  final String password;

  @override
  List<Object?> get props => [password];

  /// Jamais de mot de passe dans un journal ou un message d'erreur.
  @override
  bool get stringify => false;
}

/// La personne choisit son mot de passe et active son compte.
final class AuthActivationRequested extends AuthEvent {
  const AuthActivationRequested(this.password, this.confirmation);

  final String password;
  final String confirmation;

  @override
  List<Object?> get props => [password, confirmation];

  /// Jamais de mot de passe dans un journal ou un message d'erreur.
  @override
  bool get stringify => false;
}

/// Déverrouillage avec le verrou du téléphone.
final class AuthUnlockRequested extends AuthEvent {
  const AuthUnlockRequested();
}

final class AuthInviteChanged extends AuthEvent {
  const AuthInviteChanged(this.code);
  final String code;
  @override
  List<Object?> get props => [code];

  @override
  bool get stringify => false;
}

final class AuthInviteRetried extends AuthEvent {
  const AuthInviteRetried();
}
