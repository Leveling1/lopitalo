part of 'vitals_bloc.dart';

class VitalsState extends Equatable {
  const VitalsState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.entries = const {},
    this.pain,
    this.submitStatus = LoadStatus.initial,
    this.submitFailure,
  });

  final LoadStatus status;

  /// Données lues, avec la saisie du relevé interprétée.
  final VitalsData? data;
  final Failure? failure;

  /// Saisie du relevé en cours : code du paramètre → texte tapé.
  final Map<String, String> entries;
  final int? pain;
  final LoadStatus submitStatus;
  final Failure? submitFailure;

  VitalsState copyWith({
    LoadStatus? status,
    VitalsData? data,
    Failure? failure,
    Map<String, String>? entries,
    int? Function()? pain,
    LoadStatus? submitStatus,
    Failure? Function()? submitFailure,
  }) => VitalsState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    entries: entries ?? this.entries,
    pain: pain != null ? pain() : this.pain,
    submitStatus: submitStatus ?? this.submitStatus,
    submitFailure: submitFailure != null ? submitFailure() : this.submitFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    entries,
    pain,
    submitStatus,
    submitFailure,
  ];
}
