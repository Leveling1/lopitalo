part of 'ward_bloc.dart';

final class WardAvailabilityFilterChanged extends WardEvent {
  const WardAvailabilityFilterChanged(this.onlyFree);
  final bool onlyFree;
  @override
  List<Object?> get props => [onlyFree];
}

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
  const WardBedChanged(
    this.bedLabel,
    this.reasonIndex, {
    this.forAdmission = false,
    this.bedId,
  });

  final bool forAdmission;
  final String? bedId;
  final String bedLabel;
  final int reasonIndex;

  @override
  List<Object?> get props => [bedLabel, reasonIndex, forAdmission, bedId];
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
  const WardRoomAdded(this.name, this.prefix, this.bedCount);

  final String name;
  final String prefix;
  final int bedCount;

  @override
  List<Object?> get props => [name, prefix, bedCount];
}

/// Service touché dans l'onglet « Services ».
final class WardServiceSelected extends WardEvent {
  const WardServiceSelected(this.unitId);
  final String unitId;
  @override
  List<Object?> get props => [unitId];
}

/// Modification demandée depuis les paramètres.
final class WardRoomUpdated extends WardEvent {
  const WardRoomUpdated(this.params);
  final EditWardRoomParams params;
  @override
  List<Object?> get props => [params];
}

/// Suppression confirmée depuis les paramètres.
final class WardRoomDeleted extends WardEvent {
  const WardRoomDeleted(this.roomId);
  final String roomId;
  @override
  List<Object?> get props => [roomId];
}

final class WardServicesSearchChanged extends WardEvent {
  const WardServicesSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

/// Puce de filtre touchée sur le plan des lits.
final class WardBedFilterChanged extends WardEvent {
  const WardBedFilterChanged(this.filter);
  final WardBedFilter filter;
  @override
  List<Object?> get props => [filter];
}

/// Choix du lit et du motif dans le sélecteur.
final class WardTransferSelectionChanged extends WardEvent {
  const WardTransferSelectionChanged({this.bedId, this.reasonIndex = 0});
  final String? bedId;
  final int reasonIndex;
  @override
  List<Object?> get props => [bedId, reasonIndex];
}
