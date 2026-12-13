part of 'users_bloc.dart';

class UsersState extends Equatable {
  const UsersState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.selectedId,
    this.issued,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final LoadStatus status;
  final StaffData? data;
  final Failure? failure;
  final String? selectedId;

  /// Dernier code créé : montré une fois, jamais enregistré en clair.
  final IssuedCode? issued;

  /// Création, nouveau code, suspension.
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  UsersState copyWith({
    LoadStatus? status,
    StaffData? data,
    Failure? failure,
    String? selectedId,
    IssuedCode? issued,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => UsersState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    selectedId: selectedId ?? this.selectedId,
    issued: issued ?? this.issued,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    selectedId,
    issued,
    actionStatus,
    actionFailure,
  ];
}
