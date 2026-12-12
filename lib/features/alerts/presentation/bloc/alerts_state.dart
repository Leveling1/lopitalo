part of 'alerts_bloc.dart';

class AlertsState extends Equatable {
  const AlertsState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
  });

  final LoadStatus status;
  final AlertsData? data;
  final Failure? failure;

  AlertsState copyWith({
    LoadStatus? status,
    AlertsData? data,
    Failure? failure,
  }) => AlertsState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
