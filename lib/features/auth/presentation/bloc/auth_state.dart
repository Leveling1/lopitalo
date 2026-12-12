part of 'auth_bloc.dart';

class AuthState extends Equatable {
  const AuthState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.signInStatus = LoadStatus.initial,
    this.session,
  });

  final LoadStatus status;
  final AccessContext? data;
  final Failure? failure;

  /// Avancement de la connexion.
  final LoadStatus signInStatus;

  /// Session ouverte après la connexion.
  final Session? session;

  AuthState copyWith({
    LoadStatus? status,
    AccessContext? data,
    Failure? failure,
    LoadStatus? signInStatus,
    Session? session,
  }) => AuthState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    signInStatus: signInStatus ?? this.signInStatus,
    session: session ?? this.session,
  );

  @override
  List<Object?> get props => [status, data, failure, signInStatus, session];
}
