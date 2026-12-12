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
