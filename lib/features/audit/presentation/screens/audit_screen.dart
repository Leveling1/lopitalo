import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/presentation/widgets/audit_builder.dart';
import 'package:lopitalo/features/audit/presentation/widgets/audit_filter_sheet.dart';
import 'package:lopitalo/features/audit/presentation/widgets/audit_parts.dart';

/// Historique : qui a fait quoi, à quelle heure. Rien ne peut être effacé.
class AuditScreen extends StatelessWidget {
  const AuditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return AuditBuilder(
      builder: (context, data) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MainTopBar(
            title: 'Historique',
            subtitle: "${data.service} · aujourd'hui",
            searchHint: 'Rechercher un patient, une personne',
            account: false,
            actions: [
              if (layout.isTablet)
                AppIconButton(
                  icon: AppIcons.filter,
                  label: 'Filtrer',
                  onPressed: () => AuditFilterSheet.show(context, data),
                ),
            ],
          ),
          Expanded(
            child: switch (layout) {
              AppLayout.phone => ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.space16,
                      AppDimens.space16,
                      AppDimens.space16,
                      AppDimens.space0,
                    ),
                    child: _Filters(data: data, labels: [data.periods.first]),
                  ),
                  DayLabel(data.day),
                  EventList(events: data.events),
                ],
              ),
              AppLayout.tablet => SplitPanes(
                children: [
                  Pane(
                    width: AppDimens.auditListWidth,
                    divider: PaneDivider.right,
                    child: ListView(
                      children: [
                        DayLabel(data.day),
                        EventList(
                          events: data.events,
                          highlightedTime: data.selectedTime,
                        ),
                      ],
                    ),
                  ),
                  Pane(child: AuditDetail(data: data)),
                ],
              ),
              AppLayout.desktop => _DesktopAudit(data: data),
            },
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.data, required this.labels});

  final AuditData data;
  final Iterable<String> labels;

  @override
  Widget build(BuildContext context) {
    void open() => AuditFilterSheet.show(context, data);
    return ChipWrap(
      children: [
        for (final (i, l) in labels.indexed)
          AppChip(label: l, selected: i == 0, onTap: open),
        AppChip(label: 'Personne', icon: AppIcons.user, onTap: open),
        AppChip(label: 'Type', icon: AppIcons.filter, onTap: open),
      ],
    );
  }
}

class _DesktopAudit extends StatelessWidget {
  const _DesktopAudit({required this.data});

  final AuditData data;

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
                  child: _Filters(data: data, labels: data.desktopFilters),
                ),
                AppButton(
                  label: 'Exporter',
                  icon: AppIcons.download,
                  style: AppButtonStyle.secondary,
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: AppDimens.space8),
            AuditTable(events: data.table, highlightedTime: data.selectedTime),
          ],
        ),
      ),
      Pane(
        width: AppDimens.labEntryPaneWidth,
        divider: PaneDivider.left,
        child: AuditDetail(data: data),
      ),
    ],
  );
}
