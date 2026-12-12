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

/// Connexion avec un identifiant.
final class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested(this.identifier);

  final String identifier;

  @override
  List<Object?> get props => [identifier];
}
