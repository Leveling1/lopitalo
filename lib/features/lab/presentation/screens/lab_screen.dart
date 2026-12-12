import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_builder.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_queue_parts.dart';

/// File du laboratoire : l'attente en minutes, l'urgent d'abord.
class LabScreen extends StatelessWidget {
  const LabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return LabBuilder(
      builder: (context, data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MainTopBar(
            title: 'File du labo',
            subtitle: data.queueSubtitle,
            desktopTitle: 'Laboratoire',
            searchHint: 'Rechercher un patient, un examen',
            serviceSelector: false,
          ),
          Expanded(
            child: switch (layout) {
              AppLayout.phone => _PhoneQueue(data: data),
              AppLayout.tablet => _TabletQueue(data: data),
              AppLayout.desktop => _DesktopQueue(data: data),
            },
          ),
        ],
      ),
    );
  }
}

class _QueueTabs extends StatelessWidget {
  const _QueueTabs({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space4,
    ),
    child: SegmentedControl(labels: labels, selected: 0, onChanged: (_) {}),
  );
}

class _PhoneQueue extends StatelessWidget {
  const _PhoneQueue({required this.data});

  final LabData data;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: AppDimens.space16),
    children: [
      _QueueTabs(labels: data.queueTabs),
      DividedColumn(
        children: [
          for (final r in data.urgentQueue)
            LabQueueRow(
              request: r,
              onTap: () => context.push(AppRoutes.labEntry),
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

/// Saisie de l'examen choisi, à droite de la file.
class _EntryPane extends StatelessWidget {
  const _EntryPane({required this.data, this.desktop = false});

  final LabData data;
  final bool desktop;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: ListView(
          children: [
            SectionHeader(
              title: '${data.resultExam} · ${data.resultPatient}',
              meta: desktop ? null : data.resultPlace,
              padding: EdgeInsets.fromLTRB(
                AppDimens.space16,
                desktop ? AppDimens.space20 : AppDimens.space18,
                AppDimens.space16,
                AppDimens.space10,
              ),
            ),
            ResultFields(
              params: data.params,
              withComment: false,
              gap: desktop ? AppDimens.space12 : AppDimens.space14,
              padding: const EdgeInsets.fromLTRB(
                AppDimens.space16,
                AppDimens.space0,
                AppDimens.space16,
                AppDimens.space16,
              ),
            ),
          ],
        ),
      ),
      FormFooter(
        children: [AppButton(label: 'Valider le résultat', onPressed: () {})],
      ),
    ],
  );
}

class _TabletQueue extends StatelessWidget {
  const _TabletQueue({required this.data});

  final LabData data;

  @override
  Widget build(BuildContext context) => SplitPanes(
    children: [
      Pane(
        width: AppDimens.labQueuePaneWidth,
        divider: PaneDivider.right,
        child: ListView(
          children: [
            _QueueTabs(labels: data.queueTabsShort),
            DividedColumn(
              children: [
                for (final (i, r) in data.urgentQueue.indexed)
                  LabQueueRow(request: r, highlighted: i == 0, onTap: () {}),
              ],
            ),
          ],
        ),
      ),
      Pane(child: _EntryPane(data: data)),
    ],
  );
}

class _DesktopQueue extends StatelessWidget {
  const _DesktopQueue({required this.data});

  final LabData data;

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
                      for (var i = 0; i < data.queueFilters.length; i++)
                        AppChip(label: data.queueFilters[i], selected: i == 0),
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
            LabQueueTable(queue: data.queue),
          ],
        ),
      ),
      Pane(
        width: AppDimens.labEntryPaneWidth,
        divider: PaneDivider.left,
        child: _EntryPane(data: data, desktop: true),
      ),
    ],
  );
}
