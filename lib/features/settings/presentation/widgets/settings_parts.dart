import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/icon_box.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/navigation/nav_destination.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';

/// Icône d'une rubrique.
AppIcons topicIcon(SettingTopic topic) => switch (topic) {
  SettingTopic.profile => AppIcons.user,
  SettingTopic.pin => AppIcons.key,
  SettingTopic.textSize => AppIcons.layers,
  SettingTopic.info => AppIcons.hospital,
  SettingTopic.structure => AppIcons.bed,
  SettingTopic.services => AppIcons.hospital,
  SettingTopic.roles => AppIcons.users,
  SettingTopic.priorities => AppIcons.alert,
  SettingTopic.labExams => AppIcons.lab,
  SettingTopic.sync => AppIcons.sync,
  SettingTopic.history => AppIcons.history,
  SettingTopic.about => AppIcons.info,
  SettingTopic.shifts => AppIcons.clock,
  SettingTopic.security => AppIcons.key,
};

/// Écran ouvert par une rubrique (null : pas encore d'écran).
String? topicRoute(SettingTopic topic) => switch (topic) {
  SettingTopic.textSize => AppRoutes.settingsTextSize,
  SettingTopic.shifts => AppRoutes.settingsShifts,
  SettingTopic.security => AppRoutes.settingsSecurity,
  SettingTopic.pin => AppRoutes.settingsDeviceLock,
  SettingTopic.structure => AppRoutes.rooms,
  SettingTopic.services => AppRoutes.settingsServices,
  SettingTopic.roles => AppRoutes.settingsRole,
  SettingTopic.priorities => AppRoutes.settingsPriorities,
  SettingTopic.sync => AppRoutes.sync,
  SettingTopic.history => AppRoutes.audit,
  SettingTopic.about => AppRoutes.settingsAbout,
  _ => null,
};

/// Groupes de rubriques pour un sous-menu.
List<NavGroup> topicNavGroups(List<SettingGroup> groups) => [
  for (final g in groups)
    NavGroup(
      label: g.title,
      items: [
        for (final e in g.entries)
          NavDestination(
            id: e.topic.name,
            icon: topicIcon(e.topic),
            label: e.label,
          ),
      ],
    ),
];

/// Liste des réglages par groupe ; [selected] : rubrique ouverte à droite.
class SettingList extends StatelessWidget {
  const SettingList({
    super.key,
    required this.groups,
    this.selected,
    this.onSelected,
  });

  final List<SettingGroup> groups;
  final SettingTopic? selected;

  /// Par défaut : ouvre l'écran de la rubrique.
  final ValueChanged<SettingTopic>? onSelected;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    void open(SettingTopic topic) {
      if (onSelected != null) return onSelected!(topic);
      final route = topicRoute(topic);
      if (route != null) context.push(route);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in groups) ...[
          SectionHeader(title: g.title, meta: g.meta),
          DividedColumn(
            children: [
              for (final e in g.entries)
                ListRow(
                  minHeight: AppDimens.settingRowHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.space16,
                    vertical: AppDimens.space10,
                  ),
                  gap: AppDimens.space14,
                  highlighted: e.topic == selected,
                  leading: IconBox(
                    topicIcon(e.topic),
                    size: AppDimens.settingIconBox,
                  ),
                  title: e.label,
                  trailing: e.value == null
                      ? null
                      : Text(e.value!, style: t.subtitle),
                  // Une simple information (code de l'établissement) ne
                  // s'ouvre pas.
                  chevron: topicRoute(e.topic) != null,
                  onTap: topicRoute(e.topic) == null
                      ? null
                      : () => open(e.topic),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
