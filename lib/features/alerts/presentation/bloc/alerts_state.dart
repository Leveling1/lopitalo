part of 'alerts_bloc.dart';

class AlertsState extends Equatable {
  const AlertsState({
    this.draft = const ReminderDraft(),
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.showHandled = false,
    this.selectedId,
    this.actionStatus = LoadStatus.initial,
    this.actionFailure,
  });

  final ReminderDraft draft;
  final LoadStatus status;
  final AlertsData? data;
  final Failure? failure;

  /// Onglet « Traitées » choisi.
  final bool showHandled;

  /// Alerte détaillée.
  final String? selectedId;

  /// Dernière action et son résultat.
  final LoadStatus actionStatus;
  final Failure? actionFailure;

  AlertsState copyWith({
    ReminderDraft? draft,
    LoadStatus? status,
    AlertsData? data,
    Failure? failure,
    bool? showHandled,
    String? Function()? selectedId,
    LoadStatus? actionStatus,
    Failure? Function()? actionFailure,
  }) => AlertsState(
    draft: draft ?? this.draft,
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    showHandled: showHandled ?? this.showHandled,
    selectedId: selectedId != null ? selectedId() : this.selectedId,
    actionStatus: actionStatus ?? this.actionStatus,
    actionFailure: actionFailure != null ? actionFailure() : this.actionFailure,
  );

  @override
  List<Object?> get props => [
    draft,
    status,
    data,
    failure,
    showHandled,
    selectedId,
    actionStatus,
    actionFailure,
  ];
}

class ReminderDraft extends Equatable {
  const ReminderDraft({
    this.text = '',
    this.when = 1,
    this.repeat = 0,
    this.recipient = 0,
    this.admissionId,
    this.customTime,
  });
  final String text;
  final int when;
  final int repeat;
  final int recipient;
  final String? admissionId;
  final DateTime? customTime;
  ReminderDraft changed(AlertReminderDraftChanged e) => ReminderDraft(
    text: e.text ?? text,
    when: e.when ?? when,
    repeat: e.repeat ?? repeat,
    recipient: e.recipient ?? recipient,
    admissionId: e.admissionId ?? admissionId,
    customTime: e.when == null ? customTime : null,
  );
  ReminderDraft at(DateTime time) => ReminderDraft(
    text: text,
    when: when,
    repeat: repeat,
    recipient: recipient,
    admissionId: admissionId,
    customTime: time,
  );
  @override
  List<Object?> get props => [
    text,
    when,
    repeat,
    recipient,
    admissionId,
    customTime,
  ];
}
