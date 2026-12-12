part of 'patients_bloc.dart';

class PatientsState extends Equatable {
  const PatientsState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.query = '',
    this.results,
  });

  final LoadStatus status;
  final PatientsData? data;
  final Failure? failure;

  /// Recherche en cours et patients trouvés (tous si [query] est vide).
  final String query;
  final List<PatientRow>? results;

  PatientsState copyWith({
    LoadStatus? status,
    PatientsData? data,
    Failure? failure,
    String? query,
    List<PatientRow>? results,
  }) => PatientsState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    query: query ?? this.query,
    results: results ?? this.results,
  );

  @override
  List<Object?> get props => [status, data, failure, query, results];
}
