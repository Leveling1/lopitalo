part of 'establishment_bloc.dart';

class EstablishmentState extends Equatable {
  const EstablishmentState({
    this.step = 0,
    this.fieldErrors = const {},
    this.editRevision = 0,
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.message = '',
    this.busy = false,
    this.submitted = false,
    this.completed = false,
  });

  final Map<String, String> fieldErrors;
  final int step;
  final int editRevision;
  final LoadStatus status;
  final RegistrationDraft? data;
  final Failure? failure;
  final String message;
  final bool busy, submitted, completed;

  EstablishmentState copyWith({
    Map<String, String>? fieldErrors,
    int? step,
    int? editRevision,
    LoadStatus? status,
    RegistrationDraft? data,
    Failure? failure,
    String? message,
    bool? busy,
    bool? submitted,
    bool? completed,
  }) => EstablishmentState(
    fieldErrors: fieldErrors ?? this.fieldErrors,
    step: step ?? this.step,
    editRevision: editRevision ?? this.editRevision,
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    message: message ?? this.message,
    busy: busy ?? this.busy,
    submitted: submitted ?? this.submitted,
    completed: completed ?? this.completed,
  );

  @override
  List<Object?> get props => [
    step,
    fieldErrors,
    editRevision,
    status,
    data,
    failure,
    message,
    busy,
    submitted,
    completed,
  ];
}
