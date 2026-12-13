part of 'handover_bloc.dart';

sealed class HandoverEvent extends Equatable {
  const HandoverEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class HandoverRequested extends HandoverEvent {
  const HandoverRequested({this.reset = false});

  /// Autre session : les données précédentes sont oubliées d'abord.
  final bool reset;

  @override
  List<Object?> get props => [reset];
}

/// Onglet « À faire » ou « Faites ».
final class HandoverTabChanged extends HandoverEvent {
  const HandoverTabChanged({required this.showDone});

  final bool showDone;

  @override
  List<Object?> get props => [showDone];
}

/// Note ou tâche ajoutée depuis la feuille « Nouvelle transmission ».
final class HandoverAdded extends HandoverEvent {
  const HandoverAdded(this.entry);

  final NewHandover entry;

  @override
  List<Object?> get props => [entry];
}

/// Case d'une tâche cochée ou décochée.
final class HandoverTaskToggled extends HandoverEvent {
  const HandoverTaskToggled(this.task);

  final CareTask task;

  @override
  List<Object?> get props => [task];
}

/// Tâche touchée : son patient devient le dossier ouvert.
final class HandoverTaskOpened extends HandoverEvent {
  const HandoverTaskOpened(this.task);

  final CareTask task;

  @override
  List<Object?> get props => [task];
}
