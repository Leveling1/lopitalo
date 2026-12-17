part of 'patients_bloc.dart';

/// Action en cours sur un patient.
enum PatientAction { none, admit, seen, discharge, clinical, edit, service }

class PatientsState extends Equatable {
  const PatientsState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.query = '',
    this.results,
    this.selectedId,
    this.opening = false,
    this.action = PatientAction.none,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final LoadStatus status;
  final PatientsData? data;
  final Failure? failure;

  /// Recherche en cours et patients trouvés (tous si [query] est vide).
  final String query;
  final List<PatientRow>? results;

  /// Séjour dont la fiche est ouverte.
  final String? selectedId;

  /// Un dossier s'ouvre : la fiche attend ses données à jour.
  final bool opening;

  /// Dernière action (admission, passage, sortie) et son résultat.
  final PatientAction action;
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  PatientsState copyWith({
    LoadStatus? status,
    PatientsData? data,
    Failure? failure,
    String? query,
    List<PatientRow>? results,
    String? selectedId,
    bool? opening,
    PatientAction? action,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => PatientsState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    query: query ?? this.query,
    results: results ?? this.results,
    selectedId: selectedId ?? this.selectedId,
    opening: opening ?? this.opening,
    action: action ?? this.action,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    query,
    results,
    selectedId,
    opening,
    action,
    actionStatus,
    actionFailure,
  ];
}
