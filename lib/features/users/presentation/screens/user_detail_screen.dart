import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/data/key_value_list.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_action_listener.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_builder.dart';

/// Fiche d'un membre : état du compte, infos, actions.
class UserDetailScreen extends StatelessWidget {
  const UserDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void send(UsersEvent e) => context.read<UsersBloc>().add(e);
    return UsersActionListener(
      onSuccess: (state) {
        if (state.issued?.accountId == state.selectedId) {
          context.push(AppRoutes.userActivation);
        }
      },
      child: UsersBuilder(
        builder: (context, data) {
          final m = data.pending;
          return AppPage(
            topBar: AppTopBar(
              title: m.name,
              subtitle: m.line,
              leading: TopBarLeading.back,
              actions: [
                AppIconButton(
                  icon: AppIcons.moreVertical,
                  label: 'Plus',
                  onPressed: () {},
                ),
              ],
            ),
            body: CenteredContent(
              child: ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppDimens.space16),
                    child: AlarmBanner(
                      tone: m.isPending ? AlarmTone.watch : AlarmTone.soft,
                      icon: AppIcons.clock,
                      title: data.pendingTitle,
                      subtitle: data.pendingDetail,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.space16,
                    ),
                    child: KeyValueList(
                      items: [
                        for (final (k, v, mono) in data.pendingFacts)
                          KeyValue(k, v, mono: mono),
                      ],
                    ),
                  ),
                  const SectionHeader(title: 'Actions'),
                  DividedColumn(
                    children: [
                      _Action(
                        icon: AppIcons.qrCode,
                        label: m.isPending
                            ? "Créer un nouveau code d'activation"
                            : 'Réinitialiser le mot de passe',
                        onTap: () => send(const UsersCodeIssued()),
                      ),
                      _Action(
                        icon: AppIcons.edit,
                        label: 'Modifier le rôle et les services',
                        onTap: () => context.push(AppRoutes.userNew),
                      ),
                      _Action(
                        icon: AppIcons.lock,
                        label: m.isDisabled
                            ? 'Réactiver le compte'
                            : 'Suspendre le compte',
                        danger: !m.isDisabled,
                        onTap: () => send(const UsersSuspensionToggled()),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Action sur le compte ; [danger] : en rouge, sans chevron.
class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = danger ? p.urgent : p.ink;
    return ListRow(
      minHeight: AppDimens.examRowHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
      leading: AppIcon(icon, color: color),
      title: label,
      titleStyle: context.text.tableCellBold.copyWith(color: color),
      chevron: !danger,
      onTap: onTap,
    );
  }
}
