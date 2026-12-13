part of 'lab_bloc.dart';

sealed class LabEvent extends Equatable {
  const LabEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class LabRequested extends LabEvent {
  const LabRequested({this.reset = false});

  /// Autre session : les données précédentes sont oubliées d'abord.
  final bool reset;

  @override
  List<Object?> get props => [reset];
}

/// Onglet ou filtre de la file.
final class LabFilterChanged extends LabEvent {
  const LabFilterChanged(this.filter);

  final LabQueueFilter filter;

  @override
  List<Object?> get props => [filter];
}

/// Demande choisie dans la file, pour la saisie.
final class LabRequestSelected extends LabEvent {
  const LabRequestSelected(this.requestId);

  final String requestId;

  @override
  List<Object?> get props => [requestId];
}

/// Valeur tapée pour un paramètre.
final class LabValueChanged extends LabEvent {
  const LabValueChanged(this.parameterId, this.text);

  final String parameterId;
  final String text;

  @override
  List<Object?> get props => [parameterId, text];
}

final class LabCommentChanged extends LabEvent {
  const LabCommentChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// « Marquer reçu ».
final class LabSampleReceived extends LabEvent {
  const LabSampleReceived();
}

/// « Valider le résultat ».
final class LabResultSubmitted extends LabEvent {
  const LabResultSubmitted();
}

/// « Envoyer la demande ».
final class LabExamsOrdered extends LabEvent {
  const LabExamsOrdered(this.examTypeIds, {required this.urgent});

  final List<String> examTypeIds;
  final bool urgent;

  @override
  List<Object?> get props => [examTypeIds, urgent];
}

/// Texte du champ de recherche du catalogue.
final class LabCatalogQueryChanged extends LabEvent {
  const LabCatalogQueryChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

final class _LabCatalogSearchApplied extends LabEvent {
  const _LabCatalogSearchApplied(this.query);
  final String query;
}

final class LabCatalogExamToggled extends LabEvent {
  const LabCatalogExamToggled(this.id);
  final String id;
}

final class LabOrderUrgencyChanged extends LabEvent {
  const LabOrderUrgencyChanged(this.urgent);
  final bool urgent;
}

final class LabOrderSubmitted extends LabEvent {
  const LabOrderSubmitted();
}

/// Nouvelle ouverture du formulaire : oublie la recherche précédente.
final class LabCatalogOpened extends LabEvent {
  const LabCatalogOpened();
}

final class LabExamNameChanged extends LabEvent {
  const LabExamNameChanged(this.index, this.text);
  final int index;
  final String text;
  @override
  List<Object?> get props => [index, text];
}
