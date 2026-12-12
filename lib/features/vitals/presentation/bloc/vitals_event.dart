part of 'vitals_bloc.dart';

sealed class VitalsEvent extends Equatable {
  const VitalsEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class VitalsRequested extends VitalsEvent {
  const VitalsRequested();
}
