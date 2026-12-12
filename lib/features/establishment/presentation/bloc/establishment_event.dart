part of 'establishment_bloc.dart';

sealed class EstablishmentEvent extends Equatable {
  const EstablishmentEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class EstablishmentRequested extends EstablishmentEvent {
  const EstablishmentRequested();
}
