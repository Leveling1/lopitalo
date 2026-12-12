part of 'handover_bloc.dart';

sealed class HandoverEvent extends Equatable {
  const HandoverEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class HandoverRequested extends HandoverEvent {
  const HandoverRequested();
}
