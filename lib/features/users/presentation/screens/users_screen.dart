import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_fab.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/presentation/widgets/staff_parts.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_builder.dart';

/// Personnel de l'établissement : rôle, services et état de chaque compte.
class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return UsersBuilder(
      builder: (context, data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MainTopBar(
            title: 'Personnel',
            subtitle: layout.isPhone
                ? '${data.establishment} · ${data.accountCount} comptes'
                : '${data.accountCount} comptes',
            searchHint: 'Rechercher une personne',
            serviceSelector: false,
            account: false,
            actions: [
              if (layout.isPhone)
                AppIconButton(
                  icon: AppIcons.add,
                  label: 'Ajouter une personne',
                  onPressed: () => context.push(AppRoutes.userNew),
                ),
            ],
          ),
          Expanded(
            child: switch (layout) {
              AppLayout.phone => ListView(
                children: [
                  _Filters(labels: data.filters, extra: true),
                  const SectionHeader(
                    title: 'Par nom',
                    meta: 'actifs, à activer, suspendus',
                  ),
                  MemberList(staff: data.staff),
                ],
              ),
              AppLayout.tablet => Stack(
                children: [
                  SplitPanes(
                    children: [
                      Pane(
                        width: AppDimens.staffPaneWidth,
                        divider: PaneDivider.right,
                        child: ListView(
                          children: [
                            _Filters(labels: data.tabletFilters),
                            MemberList(staff: data.staff, highlightFirst: true),
                          ],
                        ),
                      ),
                      Pane(child: MemberDetail(data: data)),
                    ],
                  ),
                  Positioned(
                    right: AppDimens.space24,
                    bottom: AppDimens.space36,
                    child: AppFab(
                      icon: AppIcons.add,
                      label: 'Ajouter',
                      onPressed: () => context.push(AppRoutes.userNew),
                    ),
                  ),
                ],
              ),
              AppLayout.desktop => _DesktopStaff(data: data),
            },
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.labels, this.extra = false});

  final List<String> labels;
  final bool extra;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space16,
      extra ? AppDimens.space0 : AppDimens.space4,
    ),
    child: _Chips(labels: labels, extra: extra),
  );
}

class _Chips extends StatelessWidget {
  const _Chips({required this.labels, this.extra = true});

  final List<String> labels;
  final bool extra;

  @override
  Widget build(BuildContext context) => ChipWrap(
    children: [
      for (final (i, l) in labels.indexed) AppChip(label: l, selected: i == 0),
      if (extra) ...[
        const AppChip(label: 'Rôle', icon: AppIcons.filter),
        const AppChip(label: 'Service'),
      ],
    ],
  );
}

class _DesktopStaff extends StatelessWidget {
  const _DesktopStaff({required this.data});

  final StaffData data;

  @override
  Widget build(BuildContext context) => SplitPanes(
    children: [
      Pane(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimens.space24,
            vertical: AppDimens.space16,
          ),
          children: [
            Row(
              children: [
                Expanded(child: _Chips(labels: data.desktopFilters)),
                AppButton(
                  label: 'Nouveau compte',
                  icon: AppIcons.add,
                  onPressed: () => context.push(AppRoutes.userNew),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.space8),
            StaffTable(staff: data.staff),
            const SectionHeader(
              title: 'Comptes par rôle',
              meta: "rôles de l'établissement",
              padding: EdgeInsets.fromLTRB(
                AppDimens.space0,
                AppDimens.space32,
                AppDimens.space16,
                AppDimens.space10,
              ),
            ),
            RolesTable(rows: data.rolesTable),
          ],
        ),
      ),
      Pane(
        width: AppDimens.staffDetailWidth,
        divider: PaneDivider.left,
        child: MemberDetail(data: data),
      ),
    ],
  );
}
