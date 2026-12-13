part of 'establishment_bloc.dart';

sealed class EstablishmentEvent extends Equatable {
  const EstablishmentEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class EstablishmentRequested extends EstablishmentEvent {
  const EstablishmentRequested();
}

final class RegistrationEdited extends EstablishmentEvent {
  const RegistrationEdited(this.field, this.value, {this.index});
  final RegistrationField field;
  final Object value;
  final int? index;
  @override
  List<Object?> get props => [field, value, index];
}

final class RegistrationPasswordChanged extends EstablishmentEvent {
  const RegistrationPasswordChanged(this.value);
  final String value;
  // Ne jamais inclure le mot de passe dans les journaux Equatable.
}

final class RegistrationSubmitted extends EstablishmentEvent {
  const RegistrationSubmitted();
}

final class RegistrationVerified extends EstablishmentEvent {
  const RegistrationVerified(this.code);
  final String code;
}

final class RegistrationResent extends EstablishmentEvent {
  const RegistrationResent();
}

final class RegistrationStepRequested extends EstablishmentEvent {
  const RegistrationStepRequested(this.step);
  final int step;
  @override
  List<Object?> get props => [step];
}
