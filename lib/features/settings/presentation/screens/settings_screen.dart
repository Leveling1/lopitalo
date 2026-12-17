import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import '../bloc/settings_bloc.dart';
import '../widgets/settings_feedback.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/core/widgets/navigation/sub_nav.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/features/settings/presentation/widgets/about_content.dart';
import 'package:lopitalo/features/settings/presentation/widgets/alarm_levels.dart';
import 'package:lopitalo/features/settings/presentation/widgets/roles_matrix.dart';
import 'package:lopitalo/features/settings/presentation/widgets/settings_builder.dart';
import 'package:lopitalo/features/settings/presentation/widgets/settings_parts.dart';

/// Paramètres : mon compte, l'établissement (administrateurs), l'appareil.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return SettingsBuilder(
      builder: (context, data) => AppPage(
        navigation: true,
        topBar: MainTopBar(
          title: 'Paramètres',
          subtitle: '',
          search: false,
          serviceSelector: false,
          account: false,
          leading: layout.isPhone ? TopBarLeading.back : TopBarLeading.none,
          onLeading: layout.isPhone ? () => context.go(AppRoutes.home) : null,
        ),
        body: switch (layout) {
          AppLayout.phone => ListView(
            children: [SettingList(groups: data.groups)],
          ),
          AppLayout.tablet => SplitPanes(
            children: [
              Pane(
                width: AppDimens.settingsListWidth,
                divider: PaneDivider.right,
                child: ListView(
                  children: [
                    SettingList(
                      groups: data.tabletGroups,
                      selected: data.canManageSettings
                          ? SettingTopic.priorities
                          : SettingTopic.about,
                    ),
                  ],
                ),
              ),
              // Sans droit sur les réglages : « À propos » plutôt qu'un
              // formulaire vide.
              if (!data.canManageSettings)
                const Pane(child: AboutContent())
              else
                Pane(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ListView(
                          children: [
                            const SettingsFeedback(),
                            AlarmLevels(data: data, compact: true),
                          ],
                        ),
                      ),
                      FormFooter(
                        divider: false,
                        children: [
                          AppButton(
                            label: 'Enregistrer',
                            onPressed: () => context.read<SettingsBloc>().add(
                              const SettingsPrioritiesSaved(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
          AppLayout.desktop => _DesktopSettings(data: data),
        },
      ),
    );
  }
}

class _DesktopSettings extends StatelessWidget {
  const _DesktopSettings({required this.data});

  final SettingsData data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SubNav(
          groups: topicNavGroups(data.desktopGroups),
          selectedId: data.canManageUsers
              ? SettingTopic.roles.name
              : SettingTopic.about.name,
          onSelected: (d) {
            final route = topicRoute(SettingTopic.values.byName(d.id));
            if (route != null) context.push(route);
          },
        ),
        if (!data.canManageUsers)
          const Expanded(
            child: CenteredContent(
              maxWidth: AppDimens.securityGridMaxWidth,
              child: AboutContent(columns: 2),
            ),
          )
        else
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppDimens.space24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Rôles et permissions',
                        style: t.headlineSmall,
                      ),
                    ),
                    AppButton(
                      label: 'Ajouter un rôle',
                      icon: AppIcons.add,
                      style: AppButtonStyle.secondary,
                      onPressed: data.canManageUsers
                          ? () => context.push(topicRoute(SettingTopic.roles)!)
                          : null,
                    ),
                    const SizedBox(width: AppDimens.space10),
                    AppButton(
                      label: 'Modifier un rôle',
                      onPressed: data.canManageUsers
                          ? () => context.push(topicRoute(SettingTopic.roles)!)
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.space6),
                Text(
                  'Les rôles de ${data.establishment}. Cochez ce que chaque '
                  'rôle peut faire.',
                  style: t.subtitle,
                ),
                const SizedBox(height: AppDimens.space16),
                const SettingsFeedback(),
                RolesMatrix(data: data),
              ],
            ),
          ),
      ],
    );
  }
}
