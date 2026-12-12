part of 'lab_bloc.dart';

class LabState extends Equatable {
  const LabState({this.status = LoadStatus.initial, this.data, this.failure});

  final LoadStatus status;
  final LabData? data;
  final Failure? failure;

  LabState copyWith({LoadStatus? status, LabData? data, Failure? failure}) =>
      LabState(
        status: status ?? this.status,
        data: data ?? this.data,
        failure: failure ?? this.failure,
      );

  @override
  List<Object?> get props => [status, data, failure];
}
