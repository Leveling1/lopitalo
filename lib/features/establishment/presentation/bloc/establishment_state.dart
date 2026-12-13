part of 'establishment_bloc.dart';

/// Champs texte de l'assistant.
enum SetupField {
  name,
  country,
  city,
  timezone,
  newService,
  ownerLastName,
  ownerFirstName,
  ownerJobTitle,
  ownerEmail,
  ownerPassword,
}

class EstablishmentState extends Equatable {
  const EstablishmentState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.template,
    this.setup,
    this.newService = '',
    this.selectedService = 0,
    this.submitStatus = LoadStatus.initial,
    this.submitFailure,
    this.result,
  });

  final LoadStatus status;

  /// Ce que l'assistant affiche.
  final RegistrationDraft? data;
  final Failure? failure;
  final RegistrationTemplate? template;

  /// Saisie en cours.
  final EstablishmentSetup? setup;
  final String newService;
  final int selectedService;

  final LoadStatus submitStatus;
  final Failure? submitFailure;
  final RegistrationResult? result;

  EstablishmentState copyWith({
    LoadStatus? status,
    RegistrationDraft? data,
    Failure? failure,
    RegistrationTemplate? template,
    EstablishmentSetup? setup,
    String? newService,
    int? selectedService,
    LoadStatus? submitStatus,
    Failure? Function()? submitFailure,
    RegistrationResult? result,
  }) => EstablishmentState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    template: template ?? this.template,
    setup: setup ?? this.setup,
    newService: newService ?? this.newService,
    selectedService: selectedService ?? this.selectedService,
    submitStatus: submitStatus ?? this.submitStatus,
    submitFailure: submitFailure != null ? submitFailure() : this.submitFailure,
    result: result ?? this.result,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    setup,
    newService,
    selectedService,
    submitStatus,
    submitFailure,
    result,
  ];
}
