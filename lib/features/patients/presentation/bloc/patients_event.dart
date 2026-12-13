part of 'patients_bloc.dart';

sealed class PatientsEvent extends Equatable {
  const PatientsEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class PatientsRequested extends PatientsEvent {
  const PatientsRequested({this.reset = false, this.scope});

  final PatientScope? scope;

  /// Autre session : les données précédentes sont oubliées d'abord.
  final bool reset;

  @override
  List<Object?> get props => [reset, scope];
}

/// Texte tapé dans la recherche (traité après la fin de la frappe).
final class PatientsSearchChanged extends PatientsEvent {
  const PatientsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Ouvre la fiche d'un séjour (l'ouverture est tracée).
final class PatientSelected extends PatientsEvent {
  const PatientSelected(this.admissionId);

  final String admissionId;

  @override
  List<Object?> get props => [admissionId];
}

/// La fiche affichée vient d'être ouverte (l'ouverture est tracée).
final class PatientFileOpened extends PatientsEvent {
  const PatientFileOpened();
}

/// « Admettre en A2 ».
final class PatientAdmitted extends PatientsEvent {
  const PatientAdmitted(this.admission);

  final NewAdmission admission;

  @override
  List<Object?> get props => [admission];
}

/// « J'ai vu le patient ».
final class PatientSeen extends PatientsEvent {
  const PatientSeen();
}

/// « Faire sortir » le patient affiché.
final class PatientDischarged extends PatientsEvent {
  const PatientDischarged(this.kind);

  final String kind;

  @override
  List<Object?> get props => [kind];
}

/// Filtre local à la liste, indépendant du service actif de l'application.
final class PatientsFilterChanged extends PatientsEvent {
  const PatientsFilterChanged({this.archived, this.serviceId});

  final bool? archived;
  final String? serviceId;

  @override
  List<Object?> get props => [archived, serviceId];
}

final class ClinicalFollowupAdded extends PatientsEvent {
  const ClinicalFollowupAdded(this.input);
  final ClinicalFollowupInput input;
  @override
  List<Object?> get props => [input];
}

final class PatientUpdated extends PatientsEvent {
  const PatientUpdated(this.input);
  final PatientEditInput input;
  @override
  List<Object?> get props => [input];
}

/// Service choisi avant de sélectionner un lit pour l'admission.
final class AdmissionServiceSelected extends PatientsEvent {
  const AdmissionServiceSelected(this.serviceId);
  final String serviceId;
  @override
  List<Object?> get props => [serviceId];
}
