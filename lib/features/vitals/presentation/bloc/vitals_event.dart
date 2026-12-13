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

/// Douleur choisie (0 à 10).
final class VitalPainChanged extends VitalsEvent {
  const VitalPainChanged(this.pain);

  final int pain;

  @override
  List<Object?> get props => [pain];
}

/// « Enregistrer ».
final class VitalsSubmitted extends VitalsEvent {
  const VitalsSubmitted();
}
