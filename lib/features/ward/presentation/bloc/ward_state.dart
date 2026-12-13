part of 'ward_bloc.dart';

class WardState extends Equatable {
  const WardState({
    this.serviceStatus = LoadStatus.initial,
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final LoadStatus status;
  final LoadStatus serviceStatus;
  final WardPlan? data;
  final Failure? failure;

  /// Dernière action (vu, changement de lit, salle…) et son résultat.
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  WardState copyWith({
    LoadStatus? status,
    LoadStatus? serviceStatus,
    WardPlan? data,
    Failure? failure,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => WardState(
    status: status ?? this.status,
    serviceStatus: serviceStatus ?? this.serviceStatus,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    serviceStatus,
    data,
    failure,
    actionStatus,
    actionFailure,
  ];
}
