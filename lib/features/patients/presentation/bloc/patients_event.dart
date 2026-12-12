part of 'patients_bloc.dart';

sealed class PatientsEvent extends Equatable {
  const PatientsEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class PatientsRequested extends PatientsEvent {
  const PatientsRequested();
}

/// Texte tapé dans la recherche (traité après la fin de la frappe).
final class PatientsSearchChanged extends PatientsEvent {
  const PatientsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}
