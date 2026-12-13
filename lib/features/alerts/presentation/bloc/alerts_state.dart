part of 'alerts_bloc.dart';

class AlertsState extends Equatable {
  const AlertsState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.showHandled = false,
    this.selectedId,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final LoadStatus status;
  final AlertsData? data;
  final Failure? failure;

  /// Onglet « Traitées » choisi.
  final bool showHandled;

  /// Alerte détaillée.
  final String? selectedId;

  /// Dernière action et son résultat.
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  AlertsState copyWith({
    LoadStatus? status,
    AlertsData? data,
    Failure? failure,
    bool? showHandled,
    String? Function()? selectedId,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => AlertsState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    showHandled: showHandled ?? this.showHandled,
    selectedId: selectedId != null ? selectedId() : this.selectedId,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    showHandled,
    selectedId,
    actionStatus,
    actionFailure,
  ];
}
