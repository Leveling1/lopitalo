import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_action_listener.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_builder.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_entry_pane.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_queue_parts.dart';

/// File du laboratoire : l'attente en minutes, l'urgent d'abord.
class LabScreen extends StatelessWidget {
  const LabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return LabActionListener(
      actions: const {LabAction.receive, LabAction.result},
      child: LabBuilder(
        builder: (context, data) => AppPage(
          navigation: true,
          topBar: MainTopBar(
            leading: layout.isPhone ? TopBarLeading.back : TopBarLeading.none,
            title: 'File du labo',
            subtitle: data.queueSubtitle,
            desktopTitle: 'Laboratoire',
            searchHint: 'Rechercher un patient, un examen',
            serviceSelector: false,
          ),
          body: BlocSelector<LabBloc, LabState, LabQueueFilter>(
            selector: (s) => s.filter,
            builder: (context, filter) => switch (layout) {
              AppLayout.phone => _PhoneQueue(data: data, filter: filter),
              AppLayout.tablet => _TabletQueue(data: data, filter: filter),
              AppLayout.desktop => _DesktopQueue(data: data, filter: filter),
            },
          ),
        ),
      ),
    );
  }
}

/// Onglets du téléphone et de la tablette : chacun montre un filtre.
class _QueueTabs extends StatelessWidget {
  const _QueueTabs({
    required this.labels,
    required this.filters,
    required this.filter,
  });

  final List<String> labels;
  final List<LabQueueFilter> filters;
  final LabQueueFilter filter;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space4,
    ),
    child: SegmentedControl(
      labels: labels,
      selected: filters.indexOf(filter).clamp(0, filters.length - 1),
      onChanged: (i) =>
          context.read<LabBloc>().add(LabFilterChanged(filters[i])),
    ),
  );
}

/// Filtre montré par les onglets : « Toutes » n'y figure pas.
LabQueueFilter _tabFilter(LabQueueFilter f, List<LabQueueFilter> tabs) =>
    tabs.contains(f) ? f : tabs.first;

class _PhoneQueue extends StatelessWidget {
  const _PhoneQueue({required this.data, required this.filter});

  final LabData data;
  final LabQueueFilter filter;

  static const _tabs = [
    LabQueueFilter.urgent,
    LabQueueFilter.toReceive,
    LabQueueFilter.inProgress,
  ];

  @override
  Widget build(BuildContext context) {
    final shown = _tabFilter(filter, _tabs);
    final canEnter = context.allows(AppAction.enterLabResult);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppDimens.space16),
      children: [
        _QueueTabs(labels: data.queueTabs, filters: _tabs, filter: shown),
        DividedColumn(
          children: [
            for (final r in data.queue(shown))
              LabQueueRow(
                request: r,
                onTap: canEnter
                    ? () {
                        context.read<LabBloc>().add(LabRequestSelected(r.id));
                        context.push(AppRoutes.labEntry);
                      }
                    : null,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space16,
            AppDimens.space12,
            AppDimens.space16,
            AppDimens.space0,
          ),
          child: AlarmBanner(
            tone: AlarmTone.soft,
            icon: AppIcons.bell,
            title: data.reminder,
            subtitle: data.reminderDetail,
            onTap: () => context.push(AppRoutes.alertReminder),
          ),
        ),
      ],
    );
  }
}

class _TabletQueue extends StatelessWidget {
  const _TabletQueue({required this.data, required this.filter});

  final LabData data;
  final LabQueueFilter filter;

  static const _tabs = [LabQueueFilter.urgent, LabQueueFilter.toReceive];

  @override
  Widget build(BuildContext context) {
    final shown = _tabFilter(filter, _tabs);
    final canEnter = context.allows(AppAction.enterLabResult);
    return SplitPanes(
      children: [
        Pane(
          width: AppDimens.labQueuePaneWidth,
          divider: PaneDivider.right,
          child: ListView(
            children: [
              _QueueTabs(
                labels: data.queueTabsShort,
                filters: _tabs,
                filter: shown,
              ),
              DividedColumn(
                children: [
                  for (final r in data.queue(shown))
                    LabQueueRow(
                      request: r,
                      highlighted: r.id == data.entry?.requestId,
                      onTap: canEnter
                          ? () => context.read<LabBloc>().add(
                              LabRequestSelected(r.id),
                            )
                          : null,
                    ),
                ],
              ),
            ],
          ),
        ),
        // Sans le droit de saisir : pas de panneau de saisie.
        Pane(child: LabEntryPane(entry: canEnter ? data.entry : null)),
      ],
    );
  }
}

class _DesktopQueue extends StatelessWidget {
  const _DesktopQueue({required this.data, required this.filter});

  final LabData data;
  final LabQueueFilter filter;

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
                Expanded(
                  child: ChipWrap(
                    children: [
                      for (final (i, f) in LabQueueFilter.values.indexed)
                        AppChip(
                          label: data.queueFilters[i],
                          selected: f == filter,
                          onTap: () =>
                              context.read<LabBloc>().add(LabFilterChanged(f)),
                        ),
                    ],
                  ),
                ),
                AppTag(
                  label: data.reminderShort,
                  icon: AppIcons.bell,
                  style: AppTagStyle.error,
                ),
              ],
            ),
            const SizedBox(height: AppDimens.space8),
            LabQueueTable(
              queue: data.queue(filter),
              selectedId: data.entry?.requestId,
              onTap: (r) =>
                  context.read<LabBloc>().add(LabRequestSelected(r.id)),
            ),
          ],
        ),
      ),
      Pane(
        width: AppDimens.labEntryPaneWidth,
        divider: PaneDivider.left,
        child: LabEntryPane(
          entry: context.allows(AppAction.enterLabResult) ? data.entry : null,
          desktop: true,
        ),
      ),
    ],
  );
}
