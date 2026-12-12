import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Rubrique des paramètres (l'icône et l'écran en dépendent).
enum SettingTopic {
  profile,
  pin,
  textSize,
  info,
  structure,
  roles,
  priorities,
  labExams,
  sync,
  history,
  about,
}

/// Ligne de réglage : rubrique, libellé, valeur actuelle.
class SettingEntry extends Equatable {
  const SettingEntry(this.topic, this.label, [this.value]);

  final SettingTopic topic;
  final String label;
  final String? value;

  @override
  List<Object?> get props => [topic, label, value];
}

/// Groupe de réglages (« Mon compte », « Établissement »…).
class SettingGroup extends Equatable {
  const SettingGroup(this.title, this.entries, {this.meta});

  final String title;
  final String? meta;
  final List<SettingEntry> entries;

  @override
  List<Object?> get props => [title, entries];
}

/// Niveau de priorité et son délai d'alarme, réglés par l'établissement.
class AlarmLevel extends Equatable {
  const AlarmLevel(this.label, this.tone, this.delay);

  final String label;
  final PriorityTone tone;
  final String delay;

  @override
  List<Object?> get props => [label, tone, delay];
}

/// Tout ce qu'affichent les écrans des paramètres.
class SettingsData extends Equatable {
  const SettingsData({
    required this.establishment,
    required this.groups,
    required this.tabletGroups,
    required this.desktopGroups,
    required this.levels,
    required this.levelsIntro,
    required this.labReminder,
    required this.roleName,
    required this.roleAccounts,
    required this.permissions,
    required this.rolePermissions,
    required this.roles,
    required this.matrix,
    required this.textSizes,
    required this.textSize,
    required this.previewTitle,
    required this.previewDetail,
  });

  final String establishment;

  /// Téléphone : trois groupes avec la valeur de chaque réglage.
  final List<SettingGroup> groups;

  /// Tablette : rubriques sans valeur.
  final List<SettingGroup> tabletGroups;

  /// Ordinateur : sous-menu.
  final List<SettingGroup> desktopGroups;
  final List<AlarmLevel> levels;
  final String levelsIntro;
  final String labReminder;
  final String roleName;
  final String roleAccounts;
  final List<String> permissions;

  /// Droits du rôle ouvert, dans l'ordre de [permissions].
  final List<bool> rolePermissions;
  final List<String> roles;

  /// Grille permission × rôle (ordinateur).
  final List<List<bool>> matrix;
  final List<String> textSizes;
  final int textSize;
  final String previewTitle;
  final String previewDetail;

  @override
  List<Object?> get props => [establishment, groups, levels, matrix];
}
