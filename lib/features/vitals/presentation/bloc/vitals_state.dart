part of 'vitals_bloc.dart';

class VitalsState extends Equatable {
  const VitalsState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
  });

  final LoadStatus status;
  final VitalsData? data;
  final Failure? failure;

  VitalsState copyWith({
    LoadStatus? status,
    VitalsData? data,
    Failure? failure,
  }) => VitalsState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
