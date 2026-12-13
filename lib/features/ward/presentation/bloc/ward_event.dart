part of 'ward_bloc.dart';

sealed class WardEvent extends Equatable {
  const WardEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class WardRequested extends WardEvent {
  const WardRequested({this.reset = false});

  /// Autre session : les données précédentes sont oubliées d'abord.
  final bool reset;

  @override
  List<Object?> get props => [reset];
}

/// Lit touché sur le plan.
final class WardBedSelected extends WardEvent {
  const WardBedSelected(this.bed);

  final WardBed bed;

  @override
  List<Object?> get props => [bed];
}

/// « Marquer vu ».
final class WardSeen extends WardEvent {
  const WardSeen(this.admissionId);

  final String admissionId;

  @override
  List<Object?> get props => [admissionId];
}

/// « Transférer en B3 ».
final class WardBedChanged extends WardEvent {
  const WardBedChanged(this.bedLabel, this.reasonIndex);

  final String bedLabel;
  final int reasonIndex;

  @override
  List<Object?> get props => [bedLabel, reasonIndex];
}

/// Lit indisponible, ou remis en service.
final class WardBedAvailabilityToggled extends WardEvent {
  const WardBedAvailabilityToggled(this.bed);

  final WardBed bed;

  @override
  List<Object?> get props => [bed];
}

/// Salle ajoutée depuis la feuille « Ajouter une salle ».
final class WardRoomAdded extends WardEvent {
  const WardRoomAdded(this.name, this.beds);

  final String name;
  final List<String> beds;

  @override
  List<Object?> get props => [name, beds];
}

/// Service touché dans l'onglet « Services ».
final class WardServiceSelected extends WardEvent {
  const WardServiceSelected(this.unitId);
  final String unitId;
  @override
  List<Object?> get props => [unitId];
}
