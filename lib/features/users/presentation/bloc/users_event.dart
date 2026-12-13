part of 'users_bloc.dart';

sealed class UsersEvent extends Equatable {
  const UsersEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class UsersRequested extends UsersEvent {
  const UsersRequested({this.reset = false});
  final bool reset;
  @override
  List<Object?> get props => [reset];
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

final class UsersInvitationPublished extends UsersEvent {
  const UsersInvitationPublished();
}

final class UsersSearchChanged extends UsersEvent {
  const UsersSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

final class UsersFiltersChanged extends UsersEvent {
  const UsersFiltersChanged({this.status, this.role, this.service});
  final StaffStatusFilter? status;
  final String? role;
  final String? service;
  @override
  List<Object?> get props => [status, role, service];
}

/// « Enregistrer » dans le formulaire de modification du rôle et des
/// services du membre affiché.
final class UsersAssignmentUpdated extends UsersEvent {
  const UsersAssignmentUpdated(this.roleId, this.unitIds);
  final String roleId;
  final Set<String> unitIds;
  @override
  List<Object?> get props => [roleId, unitIds];
}
