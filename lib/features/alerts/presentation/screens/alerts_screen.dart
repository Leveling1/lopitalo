import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/alert_parts.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/alerts_builder.dart';

/// Centre d'alertes : quoi, qui et depuis quand.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return AlertsBuilder(
      builder: (context, data) => AppPage(
        navigation: false,
        topBar: MainTopBar(
          title: 'Alertes',
          leading: TopBarLeading.back,
          alerts: false,
          subtitle: [
            if (data.service.isNotEmpty) data.service,
            '${data.alerts.length} à traiter',
          ].join(' · '),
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
        body: BlocSelector<AlertsBloc, AlertsState, bool>(
          selector: (s) => s.showHandled,
          builder: (context, handled) {
            final shown = handled ? data.handled : data.alerts;
            return switch (layout) {
              AppLayout.phone => ListView(
                children: [
                  _Tabs(data: data, handled: handled),
                  _AlertList(alerts: shown, actions: !handled),
                ],
              ),
              AppLayout.tablet => SplitPanes(
                children: [
                  Pane(
                    width: AppDimens.alertListWidth,
                    divider: PaneDivider.right,
                    child: ListView(
                      children: [
                        _Tabs(data: data, handled: handled),
                        _AlertList(alerts: shown, navigate: false),
                      ],
                    ),
                  ),
                  Pane(child: AlertDetail(detail: data.detail)),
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
                              AppChip(
                                label: f,
                                selected: (i == 1) == handled,
                                onTap: () => context.read<AlertsBloc>().add(
                                  AlertsTabChanged(handled: i == 1),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppDimens.space8),
                        AlertTable(
                          alerts: shown,
                          selectedId: data.detail?.alert.id,
                        ),
                      ],
                    ),
                  ),
                  Pane(
                    width: AppDimens.labEntryPaneWidth,
                    divider: PaneDivider.left,
                    child: AlertDetail(detail: data.detail),
                  ),
                ],
              ),
            };
          },
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.data, required this.handled});

  final AlertsData data;
  final bool handled;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space4,
    ),
    child: SegmentedControl(
      labels: data.tabs,
      selected: handled ? 1 : 0,
      onChanged: (i) =>
          context.read<AlertsBloc>().add(AlertsTabChanged(handled: i == 1)),
    ),
  );
}

class _AlertList extends StatelessWidget {
  const _AlertList({
    required this.alerts,
    this.actions = false,
    this.navigate = true,
  });

  final List<AlertItem> alerts;
  final bool actions;
  final bool navigate;

  @override
  Widget build(BuildContext context) => DividedColumn(
    children: [
      for (final (i, a) in alerts.indexed)
        AlertRow(
          alert: a,
          actions: actions && i == 0,
          onTap: () => openAlert(context, a, navigate: navigate),
        ),
    ],
  );
}
