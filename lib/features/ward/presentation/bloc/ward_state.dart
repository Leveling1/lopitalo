part of 'ward_bloc.dart';

class WardState extends Equatable {
  const WardState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final LoadStatus status;
  final WardPlan? data;
  final Failure? failure;

  /// Dernière action (vu, changement de lit, salle…) et son résultat.
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  WardState copyWith({
    LoadStatus? status,
    WardPlan? data,
    Failure? failure,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => WardState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    actionStatus,
    actionFailure,
  ];
}
