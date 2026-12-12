part of 'patients_bloc.dart';

class PatientsState extends Equatable {
  const PatientsState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
  });

  final LoadStatus status;
  final PatientsData? data;
  final Failure? failure;

  PatientsState copyWith({
    LoadStatus? status,
    PatientsData? data,
    Failure? failure,
  }) => PatientsState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
