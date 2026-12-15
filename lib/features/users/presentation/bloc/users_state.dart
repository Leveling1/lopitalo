part of 'users_bloc.dart';

/// Dernière action lancée sur un compte, pour que chaque écran réagisse
/// seulement à la sienne.
enum UsersAction { create, code, publish, suspension, assignment }

class UsersState extends Equatable {
  const UsersState({
    this.query = '',
    this.staffStatus = StaffStatusFilter.all,
    this.role = '',
    this.service = '',
    this.visibleStaff = const [],
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.selectedId,
    this.issued,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
    this.action,
    this.publicationStatus = LoadStatus.initial,
    this.publicationFailure,
  });

  final String query;
  final StaffStatusFilter staffStatus;
  final String role;
  final String service;
  final List<StaffMember> visibleStaff;
  final LoadStatus status;
  final StaffData? data;
  final Failure? failure;
  final String? selectedId;

  /// Dernier code créé : montré une fois, jamais enregistré en clair.
  final IssuedCode? issued;

  /// Création, nouveau code, suspension.
  final LoadStatus actionStatus;
  final Failure? actionFailure;
  final UsersAction? action;
  final LoadStatus publicationStatus;
  final Failure? publicationFailure;

  UsersState copyWith({
    String? query,
    StaffStatusFilter? staffStatus,
    String? role,
    String? service,
    List<StaffMember>? visibleStaff,
    LoadStatus? status,
    StaffData? data,
    Failure? failure,
    String? selectedId,
    IssuedCode? issued,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
    UsersAction? action,
    LoadStatus? publicationStatus,
    Failure? Function()? publicationFailure,
  }) => UsersState(
    query: query ?? this.query,
    staffStatus: staffStatus ?? this.staffStatus,
    role: role ?? this.role,
    service: service ?? this.service,
    visibleStaff: visibleStaff ?? this.visibleStaff,
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    selectedId: selectedId ?? this.selectedId,
    issued: issued ?? this.issued,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
    action: action ?? this.action,
    publicationStatus: publicationStatus ?? this.publicationStatus,
    publicationFailure: publicationFailure != null
        ? publicationFailure()
        : this.publicationFailure,
  );

  @override
  List<Object?> get props => [
    query,
    staffStatus,
    role,
    service,
    visibleStaff,
    status,
    data,
    failure,
    selectedId,
    issued,
    actionStatus,
    actionFailure,
    action,
    publicationStatus,
    publicationFailure,
  ];
}
