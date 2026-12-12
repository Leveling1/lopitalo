part of 'ward_bloc.dart';

class WardState extends Equatable {
  const WardState({this.status = LoadStatus.initial, this.data, this.failure});

  final LoadStatus status;
  final WardPlan? data;
  final Failure? failure;

  WardState copyWith({LoadStatus? status, WardPlan? data, Failure? failure}) =>
      WardState(
        status: status ?? this.status,
        data: data ?? this.data,
        failure: failure ?? this.failure,
      );

  @override
  List<Object?> get props => [status, data, failure];
}
