part of 'handover_bloc.dart';

class HandoverState extends Equatable {
  const HandoverState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.showDone = false,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final LoadStatus status;
  final HandoverData? data;
  final Failure? failure;

  /// Onglet « Faites » choisi.
  final bool showDone;

  /// Dernier ajout ou coche, et son résultat.
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  HandoverState copyWith({
    LoadStatus? status,
    HandoverData? data,
    Failure? failure,
    bool? showDone,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => HandoverState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    showDone: showDone ?? this.showDone,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    showDone,
    actionStatus,
    actionFailure,
  ];
}
