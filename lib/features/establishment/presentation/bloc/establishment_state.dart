part of 'establishment_bloc.dart';

class EstablishmentState extends Equatable {
  const EstablishmentState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
  });

  final LoadStatus status;
  final RegistrationDraft? data;
  final Failure? failure;

  EstablishmentState copyWith({
    LoadStatus? status,
    RegistrationDraft? data,
    Failure? failure,
  }) => EstablishmentState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
