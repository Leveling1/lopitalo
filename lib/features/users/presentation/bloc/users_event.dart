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
