part of 'home_bloc.dart';

sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class HomeRequested extends HomeEvent {
  const HomeRequested({this.reset = false});

  /// Autre session : les données précédentes sont oubliées d'abord.
  final bool reset;

  @override
  List<Object?> get props => [reset];
}

/// Patient touché : il devient le dossier ouvert.
final class HomePatientOpened extends HomeEvent {
  const HomePatientOpened(this.patientId, this.admissionId);

  final String patientId;
  final String? admissionId;

  @override
  List<Object?> get props => [patientId, admissionId];
}

/// Tâche cochée.
final class HomeTaskCompleted extends HomeEvent {
  const HomeTaskCompleted(this.taskId);

  final String taskId;

  @override
  List<Object?> get props => [taskId];
}

/// Demande touchée : le labo doit ouvrir sa saisie directement.
final class HomeExamOpened extends HomeEvent {
  const HomeExamOpened(this.requestId);
  final String requestId;
  @override
  List<Object?> get props => [requestId];
}
