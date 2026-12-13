import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_fab.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/series_view.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/series_chart.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/sheet_toolbar.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/vitals_builder.dart';

/// Constantes d'un patient : une courbe à la fois sur téléphone, la feuille
/// de surveillance complète sur grand écran.
class VitalsScreen extends StatelessWidget {
  const VitalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return VitalsBuilder(
      builder: (context, data) => data.readingCount == 0
          ? AppPage(
              topBar: AppTopBar(
                title: 'Constantes',
                subtitle: data.patient,
                leading: TopBarLeading.back,
              ),
              body: Center(
                child: EmptyState(
                  icon: AppIcons.vitalSigns,
                  title: 'Aucun relevé pour ce patient',
                  detail: 'Les courbes apparaîtront après le premier relevé.',
                  action: context.allows(AppAction.recordVitals)
                      ? AppButton(
                          label: 'Nouveau relevé',
                          icon: AppIcons.add,
                          onPressed: () => context.push(AppRoutes.vitalsNew),
                        )
                      : null,
                ),
              ),
            )
          : switch (layout) {
              AppLayout.phone => AppPage(
                topBar: AppTopBar(
                  title: 'Constantes',
                  subtitle: data.patient,
                  leading: TopBarLeading.back,
                  actions: [
                    AppIconButton(
                      icon: AppIcons.calendar,
                      label: 'Période',
                      onPressed: () => context.push(AppRoutes.vitalsHistory),
                    ),
                  ],
                ),
                body: SeriesView(data: data),
              ),
              AppLayout.tablet => _TabletSheet(data: data),
              AppLayout.desktop => _DesktopSheet(data: data),
            },
    );
  }
}

class _TabletSheet extends StatelessWidget {
  const _TabletSheet({required this.data});

  final VitalsData data;

  @override
  Widget build(BuildContext context) => AppPage(
    topBar: AppTopBar(
      title: 'Feuille de surveillance',
      subtitle: '${data.patient} · 48 dernières heures',
      leading: TopBarLeading.back,
      actions: [
        AppIconButton(
          icon: AppIcons.calendar,
          label: 'Période',
          onPressed: () => context.push(AppRoutes.vitalsHistory),
        ),
      ],
    ),
    body: Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: AppDimens.fabClearance),
          children: [
            SheetToolbar(periods: data.periods),
            ObservationSheet(data: data),
          ],
        ),
        if (context.allows(AppAction.recordVitals))
          Positioned(
            right: AppDimens.space24,
            bottom: AppDimens.space36,
            child: AppFab(
              icon: AppIcons.add,
              label: 'Nouveau relevé',
              onPressed: () => context.push(AppRoutes.vitalsNew),
            ),
          ),
      ],
    ),
  );
}

class _DesktopSheet extends StatelessWidget {
  const _DesktopSheet({required this.data});

  final VitalsData data;

  @override
  Widget build(BuildContext context) => AppPage(
    topBar: MainTopBar(
      title: 'Feuille de surveillance',
      desktopTitle: '${data.patient} · Feuille de surveillance',
      serviceSelector: false,
    ),
    body: SplitPanes(
      children: [
        Pane(
          divider: PaneDivider.right,
          child: ListView(
            children: [
              SheetToolbar(
                periods: data.periods,
                action: context.allows(AppAction.recordVitals)
                    ? AppButton(
                        label: 'Nouveau relevé',
                        icon: AppIcons.add,
                        onPressed: () => context.push(AppRoutes.vitalsNew),
                      )
                    : null,
              ),
              ObservationSheet(
                data: data,
                rowHeight: AppDimens.sheetRowHeightDesktop,
              ),
            ],
          ),
        ),
        Pane(
          width: AppDimens.valuesPaneWidth,
          child: ValuesPane(data: data),
        ),
      ],
    ),
  );
}
