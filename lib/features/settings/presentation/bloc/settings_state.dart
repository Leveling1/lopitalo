part of 'settings_bloc.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
  });

  final LoadStatus status;
  final SettingsData? data;
  final Failure? failure;

  SettingsState copyWith({
    LoadStatus? status,
    SettingsData? data,
    Failure? failure,
  }) => SettingsState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure];
}
