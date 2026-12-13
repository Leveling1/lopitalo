part of 'settings_bloc.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.status = LoadStatus.initial,
    this.actionStatus = LoadStatus.initial,
    this.data,
    this.failure,
    this.priorityDrafts = const {},
    this.roleDraft,
    this.dayHour,
    this.nightHour,
  });
  final LoadStatus status, actionStatus;
  final SettingsData? data;
  final Failure? failure;
  final Map<String, AlarmLevel> priorityDrafts;
  final SettingsRole? roleDraft;
  final int? dayHour, nightHour;
  SettingsState copyWith({
    LoadStatus? status,
    LoadStatus? actionStatus,
    SettingsData? data,
    Failure? failure,
    bool clearFailure = false,
    Map<String, AlarmLevel>? priorityDrafts,
    SettingsRole? roleDraft,
    int? dayHour,
    int? nightHour,
  }) => SettingsState(
    status: status ?? this.status,
    actionStatus: actionStatus ?? this.actionStatus,
    data: data ?? this.data,
    failure: clearFailure ? null : failure ?? this.failure,
    priorityDrafts: priorityDrafts ?? this.priorityDrafts,
    roleDraft: roleDraft ?? this.roleDraft,
    dayHour: dayHour ?? this.dayHour,
    nightHour: nightHour ?? this.nightHour,
  );
  @override
  List<Object?> get props => [
    status,
    actionStatus,
    data,
    failure,
    priorityDrafts,
    roleDraft,
    dayHour,
    nightHour,
  ];
}
