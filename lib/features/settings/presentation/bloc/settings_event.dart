part of 'settings_bloc.dart';

sealed class SettingsEvent extends Equatable {
  const SettingsEvent();
  @override
  List<Object?> get props => [];
}

final class SettingsRequested extends SettingsEvent {
  const SettingsRequested({this.reset = false});
  final bool reset;
  @override
  List<Object?> get props => [reset];
}

final class SettingsPriorityEdited extends SettingsEvent {
  const SettingsPriorityEdited(this.level);
  final AlarmLevel level;
  @override
  List<Object?> get props => [level];
}

final class SettingsPrioritiesSaved extends SettingsEvent {
  const SettingsPrioritiesSaved();
}

final class SettingsRoleSelected extends SettingsEvent {
  const SettingsRoleSelected(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

final class SettingsRoleEdited extends SettingsEvent {
  const SettingsRoleEdited(this.role);
  final SettingsRole role;
  @override
  List<Object?> get props => [role];
}

final class SettingsRoleSaved extends SettingsEvent {
  const SettingsRoleSaved();
}

final class SettingsTextSizeChanged extends SettingsEvent {
  const SettingsTextSizeChanged(this.size);
  final int size;
  @override
  List<Object?> get props => [size];
}

final class SettingsShiftEdited extends SettingsEvent {
  const SettingsShiftEdited({this.day, this.night});
  final int? day, night;
  @override
  List<Object?> get props => [day, night];
}

final class SettingsShiftsSaved extends SettingsEvent {
  const SettingsShiftsSaved();
}

final class SettingsPriorityFieldChanged extends SettingsEvent {
  const SettingsPriorityFieldChanged(
    this.id, {
    this.name,
    this.tone,
    this.delay,
  });
  final String id;
  final String? name, tone, delay;
  @override
  List<Object?> get props => [id, name, tone, delay];
}

final class SettingsRolePermissionChanged extends SettingsEvent {
  const SettingsRolePermissionChanged(this.code, this.value);
  final String code;
  final bool value;
  @override
  List<Object?> get props => [code, value];
}

final class SettingsMatrixPermissionChanged extends SettingsEvent {
  const SettingsMatrixPermissionChanged(this.id, this.index, this.value);
  final String id;
  final int index;
  final bool value;
  @override
  List<Object?> get props => [id, index, value];
}

final class SettingsShiftHourChanged extends SettingsEvent {
  const SettingsShiftHourChanged(this.hour, {required this.day});
  final String hour;
  final bool day;
  @override
  List<Object?> get props => [hour, day];
}

final class SettingsServiceSaved extends SettingsEvent {
  const SettingsServiceSaved(this.service);
  final SettingsServiceEdit service;
  @override
  List<Object?> get props => [service];
}
