part of 'ward_bloc.dart';

sealed class WardEvent extends Equatable {
  const WardEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class WardRequested extends WardEvent {
  const WardRequested();
}
