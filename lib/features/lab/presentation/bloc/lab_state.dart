part of 'lab_bloc.dart';

/// Action en cours sur le laboratoire.
enum LabAction { none, order, receive, result }

class LabState extends Equatable {
  const LabState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.catalog = const [],
    this.catalogQuery = '',
    this.chosenExamIds = const {},
    this.orderUrgent = true,
    this.examNames = const [''],
    this.filter = LabQueueFilter.urgent,
    this.selectedId,
    this.values = const {},
    this.comment = '',
    this.action = LabAction.none,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final LoadStatus status;
  final LabData? data;
  final Failure? failure;
  final LabQueueFilter filter;
  final List<CatalogExam> catalog;
  final String catalogQuery;
  final Set<String> chosenExamIds;
  final bool orderUrgent;
  final List<String> examNames;
  int get examCount => examNames.where((name) => name.trim().isNotEmpty).length;

  /// Demande saisie, et les valeurs tapées pour elle.
  final String? selectedId;
  final Map<String, String> values;
  final String comment;
  final LabAction action;
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  LabState copyWith({
    LoadStatus? status,
    LabData? data,
    Failure? failure,
    LabQueueFilter? filter,
    List<CatalogExam>? catalog,
    String? catalogQuery,
    Set<String>? chosenExamIds,
    bool? orderUrgent,
    List<String>? examNames,
    String? Function()? selectedId,
    Map<String, String>? values,
    String? comment,
    LabAction? action,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => LabState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    filter: filter ?? this.filter,
    catalog: catalog ?? this.catalog,
    catalogQuery: catalogQuery ?? this.catalogQuery,
    chosenExamIds: chosenExamIds ?? this.chosenExamIds,
    orderUrgent: orderUrgent ?? this.orderUrgent,
    examNames: examNames ?? this.examNames,
    selectedId: selectedId != null ? selectedId() : this.selectedId,
    values: values ?? this.values,
    comment: comment ?? this.comment,
    action: action ?? this.action,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    filter,
    catalog,
    catalogQuery,
    chosenExamIds,
    orderUrgent,
    examNames,
    selectedId,
    values,
    comment,
    action,
    actionStatus,
    actionFailure,
  ];
}
