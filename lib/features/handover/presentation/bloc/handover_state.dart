part of 'handover_bloc.dart';

class HandoverState extends Equatable {
  const HandoverState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
  });

  final LoadStatus status;
  final HandoverData? data;
  final Failure? failure;

  HandoverState copyWith({
    LoadStatus? status,
    HandoverData? data,
    Failure? failure,
  }) => HandoverState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
