part of 'establishment_bloc.dart';

sealed class EstablishmentEvent extends Equatable {
  const EstablishmentEvent();

  @override
  List<Object?> get props => [];
}

/// Demande le modèle de départ (à l'ouverture, ou pour réessayer).
final class EstablishmentRequested extends EstablishmentEvent {
  const EstablishmentRequested();
}

/// Un champ texte de l'assistant change.
final class EstablishmentFieldChanged extends EstablishmentEvent {
  const EstablishmentFieldChanged(this.field, this.value);

  final SetupField field;
  final String value;

  @override
  List<Object?> get props => [field, value];

  /// Jamais de mot de passe dans un journal ou un message d'erreur.
  @override
  bool get stringify => false;
}

final class EstablishmentTypeSelected extends EstablishmentEvent {
  const EstablishmentTypeSelected(this.type);

  final String type;

  @override
  List<Object?> get props => [type];
}

/// Ajoute un service (saisi, ou une suggestion).
final class EstablishmentServiceAdded extends EstablishmentEvent {
  const EstablishmentServiceAdded([this.name]);

  /// `null` : le service saisi dans le champ.
  final String? name;

  @override
  List<Object?> get props => [name];
}

final class EstablishmentServiceRemoved extends EstablishmentEvent {
  const EstablishmentServiceRemoved(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

/// Service affiché à l'étape « Salles et lits ».
final class EstablishmentServiceSelected extends EstablishmentEvent {
  const EstablishmentServiceSelected(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

final class EstablishmentRoomAdded extends EstablishmentEvent {
  const EstablishmentRoomAdded(this.name, this.prefix, this.bedCount);

  final String name;
  final String prefix;
  final int bedCount;

  @override
  List<Object?> get props => [name, prefix, bedCount];
}

/// Coche ou décoche un droit d'un rôle.
final class EstablishmentRightToggled extends EstablishmentEvent {
  const EstablishmentRightToggled(this.role, this.right, this.value);

  final int role;
  final int right;
  final bool value;

  @override
  List<Object?> get props => [role, right, value];
}

final class EstablishmentRoleAdded extends EstablishmentEvent {
  const EstablishmentRoleAdded();
}

/// Crée l'établissement.
final class EstablishmentSubmitted extends EstablishmentEvent {
  const EstablishmentSubmitted();
}
