part of 'users_bloc.dart';

sealed class UsersEvent extends Equatable {
  const UsersEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class UsersRequested extends UsersEvent {
  const UsersRequested();
}

/// Ouvre la fiche d'un membre.
final class UsersMemberSelected extends UsersEvent {
  const UsersMemberSelected(this.accountId);

  final String accountId;

  @override
  List<Object?> get props => [accountId];
}

/// « Créer et inviter ».
final class UsersAccountCreated extends UsersEvent {
  const UsersAccountCreated(this.staff);

  final NewStaff staff;

  @override
  List<Object?> get props => [staff];
}

/// Nouveau code pour le membre affiché.
final class UsersCodeIssued extends UsersEvent {
  const UsersCodeIssued();
}

/// Suspend ou réactive le membre affiché.
final class UsersSuspensionToggled extends UsersEvent {
  const UsersSuspensionToggled();
}
