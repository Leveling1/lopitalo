part of 'vitals_bloc.dart';

sealed class VitalsEvent extends Equatable {
  const VitalsEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class VitalsRequested extends VitalsEvent {
  const VitalsRequested({this.reset = false});

  /// Autre session : les données précédentes sont oubliées d'abord.
  final bool reset;

  @override
  List<Object?> get props => [reset];
}

/// Texte tapé pour un paramètre du relevé.
final class VitalInputChanged extends VitalsEvent {
  const VitalInputChanged(this.code, this.text);

  final String code;
  final String text;

  @override
  List<Object?> get props => [code, text];
}

/// Texte tapé pour une des deux composantes de la tension.
final class VitalPressureChanged extends VitalsEvent {
  const VitalPressureChanged(this.code, this.text, {required this.systolic});

  final String code;
  final String text;
  final bool systolic;

  @override
  List<Object?> get props => [code, text, systolic];
}

/// Douleur choisie (0 à 10).
final class VitalPainChanged extends VitalsEvent {
  const VitalPainChanged(this.pain);

  final int pain;

  @override
  List<Object?> get props => [pain];
}

/// Formulaire fermé : la saisie non enregistrée est oubliée, pour ne pas
/// la retrouver plus tard avec une autre heure.
final class VitalsEntryDiscarded extends VitalsEvent {
  const VitalsEntryDiscarded();
}

/// « Enregistrer ».
final class VitalsSubmitted extends VitalsEvent {
  const VitalsSubmitted();
}

/// Ouvre ou annule le brouillon de correction, sans écrire en base.
final class VitalsEditStarted extends VitalsEvent {
  const VitalsEditStarted(this.entry);
  final ReadingEntry? entry;
  @override
  List<Object?> get props => [entry];
}
