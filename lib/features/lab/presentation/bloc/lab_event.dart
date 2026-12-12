part of 'lab_bloc.dart';

sealed class LabEvent extends Equatable {
  const LabEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class LabRequested extends LabEvent {
  const LabRequested();
}
