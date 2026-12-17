import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/access/permissions.dart';

enum SettingTopic {
  profile,
  pin,
  textSize,
  info,
  structure,
  services,
  roles,
  priorities,
  labExams,
  shifts,
  security,
  sync,
  history,
  about,
}

class SettingEntry extends Equatable {
  const SettingEntry(this.topic, this.label, [this.value]);
  final SettingTopic topic;
  final String label;
  final String? value;
  @override
  List<Object?> get props => [topic, label, value];
}

class SettingGroup extends Equatable {
  const SettingGroup(this.title, this.entries, {this.meta});
  final String title;
  final List<SettingEntry> entries;
  final String? meta;
  @override
  List<Object?> get props => [title, entries, meta];
}

class AlarmLevel extends Equatable {
  const AlarmLevel(
    this.label,
    this.tone,
    this.delay, {
    this.id = '',
    this.delayMinutes,
  });
  final String id, label, delay;
  final PriorityTone tone;
  final int? delayMinutes;
  @override
  List<Object?> get props => [id, label, tone, delay, delayMinutes];
}

class SettingsRole extends Equatable {
  const SettingsRole({
    required this.id,
    required this.name,
    required this.permissions,
    this.scope = RoleScopes.ownUnits,
    this.description = '',
    this.isSystem = false,
  });
  final String id, name, scope, description;
  final Set<String> permissions;
  final bool isSystem;
  SettingsRole copyWith({
    String? name,
    Set<String>? permissions,
    String? scope,
    String? description,
  }) => SettingsRole(
    id: id,
    name: name ?? this.name,
    permissions: permissions ?? this.permissions,
    scope: scope ?? this.scope,
    description: description ?? this.description,
    isSystem: isSystem,
  );
  @override
  List<Object?> get props => [
    id,
    name,
    permissions,
    scope,
    description,
    isSystem,
  ];
}

class SettingsData extends Equatable {
  const SettingsData({
    this.services = const [],
    required this.establishment,
    required this.groups,
    required this.levels,
    required this.roleItems,
    required this.textSize,
    required this.dayShiftHour,
    required this.nightShiftHour,
    required this.securitySettings,
    required this.canManageSettings,
    required this.canManageUsers,
  });
  final List<SettingsService> services;
  final String establishment;
  final List<SettingGroup> groups;
  List<SettingGroup> get tabletGroups => groups;
  List<SettingGroup> get desktopGroups => groups;
  final List<AlarmLevel> levels;
  final List<SettingsRole> roleItems;
  final int textSize, dayShiftHour, nightShiftHour;
  final Map<String, String> securitySettings;
  final bool canManageSettings, canManageUsers;
  List<String> get roles => [for (final r in roleItems) r.name];
  List<String> get permissions => [
    for (final p in Permissions.catalog) p.label,
  ];
  List<List<bool>> get matrix => [
    for (final p in Permissions.catalog)
      [for (final r in roleItems) r.permissions.contains(p.code)],
  ];
  static final hours = List.generate(24, (hour) => '$hour');
  static const textSizes = ['Normale', 'Grande', 'Très grande'];
  static const textScales = [1.0, 1.15, 1.3];
  static const previewTitle = 'Aperçu du texte';
  static const previewDetail =
      'Les informations restent lisibles pendant la garde.';
  static const levelsIntro =
      'Noms, couleurs et délais des niveaux de priorité de cet établissement.';
  @override
  List<Object?> get props => [
    establishment,
    services,
    groups,
    levels,
    roleItems,
    textSize,
    dayShiftHour,
    nightShiftHour,
    securitySettings,
    canManageSettings,
    canManageUsers,
  ];
}

/// Service configurable, identifié indépendamment de son nom.
sealed class SettingsServiceEdit extends Equatable {
  const SettingsServiceEdit();
}

class SettingsService extends SettingsServiceEdit {
  const SettingsService({
    this.id = '',
    required this.name,
    this.shortName = '',
    this.kind = 'care',
    this.fields = const {},
  });
  final String id, name, shortName, kind;
  final Map<ServiceFieldKind, List<ServiceField>> fields;
  String get kindLabel =>
      kind == 'technical' ? 'Plateau technique' : 'Service de soins';
  @override
  List<Object?> get props => [id, name, shortName, kind, fields];
}

class SettingsServiceFieldEdit extends SettingsServiceEdit {
  const SettingsServiceFieldEdit(
    this.serviceId,
    this.kind,
    this.field, {
    this.measurementUnit,
  });
  final String serviceId;
  final ServiceFieldKind kind;
  final ServiceField field;
  final String? measurementUnit;

  @override
  List<Object?> get props => [serviceId, kind, field, measurementUnit];
}
