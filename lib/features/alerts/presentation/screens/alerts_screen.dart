import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/alert_parts.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/alerts_builder.dart';

/// Centre d'alertes : quoi, qui et depuis quand.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return AlertsBuilder(
      builder: (context, data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MainTopBar(
            title: 'Alertes',
            subtitle: '${data.service} · ${data.alerts.length} à traiter',
            search: false,
            serviceSelector: false,
            account: false,
            actions: [
              AppIconButton(
                icon: AppIcons.settings,
                label: 'Réglages des alertes',
                onPressed: () => context.push(AppRoutes.alertSettings),
              ),
            ],
          ),
          Expanded(
            child: switch (layout) {
              AppLayout.phone => ListView(
                children: [
                  _Tabs(data: data),
                  _AlertList(data: data, actions: true),
                ],
              ),
              AppLayout.tablet => SplitPanes(
                children: [
                  Pane(
                    width: AppDimens.alertListWidth,
                    divider: PaneDivider.right,
                    child: ListView(
                      children: [
                        _Tabs(data: data),
                        _AlertList(data: data),
                      ],
                    ),
                  ),
                  Pane(child: AlertDetail(data: data)),
                ],
              ),
              AppLayout.desktop => SplitPanes(
                children: [
                  Pane(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.space24,
                        vertical: AppDimens.space16,
                      ),
                      children: [
                        ChipWrap(
                          children: [
                            for (final (i, f) in data.tableFilters.indexed)
                              AppChip(label: f, selected: i == 0),
                            const AppChip(label: 'Type', icon: AppIcons.filter),
                          ],
                        ),
                        const SizedBox(height: AppDimens.space8),
                        AlertTable(data: data),
                      ],
                    ),
                  ),
                  Pane(
                    width: AppDimens.labEntryPaneWidth,
                    divider: PaneDivider.left,
                    child: AlertDetail(data: data),
                  ),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.data});

  final AlertsData data;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space4,
    ),
    child: SegmentedControl(labels: data.tabs, selected: 0, onChanged: (_) {}),
  );
}

class _AlertList extends StatelessWidget {
  const _AlertList({required this.data, this.actions = false});

  final AlertsData data;
  final bool actions;

  @override
  Widget build(BuildContext context) => DividedColumn(
    children: [
      for (final (i, a) in data.alerts.indexed)
        AlertRow(
          alert: a,
          actions: actions && i == 0,
          onTap: () => openAlert(context, data, a),
        ),
    ],
  );
}
