part of 'lab_bloc.dart';

/// Action en cours sur le laboratoire.
enum LabAction { none, order, receive, result }

class LabState extends Equatable {
  const LabState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.filter = LabQueueFilter.urgent,
    this.selectedId,
    this.values = const {},
    this.comment = '',
    this.action = LabAction.none,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final LoadStatus status;
  final LabData? data;
  final Failure? failure;
  final LabQueueFilter filter;

  /// Demande saisie, et les valeurs tapées pour elle.
  final String? selectedId;
  final Map<String, String> values;
  final String comment;
  final LabAction action;
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  LabState copyWith({
    LoadStatus? status,
    LabData? data,
    Failure? failure,
    LabQueueFilter? filter,
    String? Function()? selectedId,
    Map<String, String>? values,
    String? comment,
    LabAction? action,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => LabState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    filter: filter ?? this.filter,
    selectedId: selectedId != null ? selectedId() : this.selectedId,
    values: values ?? this.values,
    comment: comment ?? this.comment,
    action: action ?? this.action,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    filter,
    selectedId,
    values,
    comment,
    action,
    actionStatus,
    actionFailure,
  ];
}
