import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/icon_box.dart';
import 'package:lopitalo/core/widgets/data/key_value_list.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';

/// Icône de chaque type d'alerte.
AppIcons alertIcon(AlertKind kind) => switch (kind) {
  AlertKind.notSeen => AppIcons.clock,
  AlertKind.urgentExam => AppIcons.bell,
  AlertKind.result => AppIcons.lab,
  AlertKind.dischargeOverdue => AppIcons.calendar,
  AlertKind.reminder => AppIcons.bell,
};

/// Ouvre une alerte : elle est détaillée et son patient devient le dossier
/// ouvert ; avec [navigate], l'écran lié s'ouvre aussi.
void openAlert(BuildContext context, AlertItem a, {bool navigate = true}) {
  context.read<AlertsBloc>().add(AlertSelected(a));
  if (!navigate || a.patientId == null) return;
  context.push(switch (a.kind) {
    AlertKind.urgentExam => AppRoutes.alertReminder,
    AlertKind.result => AppRoutes.labResult,
    AlertKind.reminder => AppRoutes.handoverThread,
    AlertKind.notSeen || AlertKind.dischargeOverdue => AppRoutes.patientFile,
  });
}

/// Alerte : quoi, qui, depuis quand ; [actions] pour la plus urgente.
class AlertRow extends StatelessWidget {
  const AlertRow({
    super.key,
    required this.alert,
    required this.onTap,
    this.actions = false,
  });

  final AlertItem alert;
  final VoidCallback onTap;
  final bool actions;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return ListRow(
      crossAxisAlignment: CrossAxisAlignment.start,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      onTap: onTap,
      leading: IconBox(
        alertIcon(alert.kind),
        size: AppDimens.alertIconBox,
        tone: alert.urgent ? IconBoxTone.urgent : IconBoxTone.tint,
      ),
      titleWidget: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(alert.title, style: t.item)),
          const SizedBox(width: AppDimens.space8),
          Text(alert.time, style: t.monoSubtitle),
        ],
      ),
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(alert.subtitle, style: t.subtitle),
          if (actions) ...[
            const SizedBox(height: AppDimens.space10),
            Row(
              children: [
                if (alert.kind == AlertKind.notSeen &&
                    context.allows(AppAction.markSeen)) ...[
                  AppButton(
                    label: 'Marquer « vu »',
                    size: AppButtonSize.small,
                    compact: true,
                    onPressed: () =>
                        context.read<AlertsBloc>().add(AlertSeen(alert)),
                  ),
                  const SizedBox(width: AppDimens.space8),
                ],
                AppButton(
                  label: 'Ouvrir',
                  size: AppButtonSize.small,
                  style: AppButtonStyle.secondary,
                  compact: true,
                  onPressed: onTap,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Détail d'une alerte, avec tout le contexte.
class AlertDetail extends StatelessWidget {
  const AlertDetail({super.key, required this.detail});

  final AlertDetailInfo? detail;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    if (d == null) {
      return const Center(
        child: EmptyState(
          icon: AppIcons.checkCircle,
          title: 'Aucune alerte à traiter',
        ),
      );
    }
    final t = context.text;
    final a = d.alert;
    return ListView(
      padding: const EdgeInsets.all(AppDimens.space24),
      children: [
        Row(
          children: [
            IconBox(
              alertIcon(a.kind),
              size: AppDimens.avatar,
              tone: a.urgent ? IconBoxTone.urgent : IconBoxTone.tint,
            ),
            const SizedBox(width: AppDimens.space12),
            Expanded(child: Text(a.title, style: t.headlineSmall)),
          ],
        ),
        const SizedBox(height: AppDimens.space16),
        KeyValueList(
          items: [
            KeyValue('Patient', d.patient),
            KeyValue(
              'Priorité',
              d.priority,
              child: PriorityTag(
                label: d.priority,
                tone: d.tone,
                size: PriorityTagSize.small,
              ),
            ),
            for (final (label, value) in d.facts)
              KeyValue(label, value, mono: label == 'Dernière visite'),
          ],
        ),
        const SizedBox(height: AppDimens.space16),
        Row(
          children: [
            if (a.kind == AlertKind.notSeen &&
                context.allows(AppAction.markSeen)) ...[
              Expanded(
                child: AppButton(
                  label: 'Marquer « vu »',
                  onPressed: () => context.read<AlertsBloc>().add(AlertSeen(a)),
                ),
              ),
              const SizedBox(width: AppDimens.space12),
            ],
            if (context.allows(AppAction.readPatients))
              Expanded(
                child: AppButton(
                  label: 'Ouvrir la fiche',
                  style: AppButtonStyle.secondary,
                  onPressed: () {
                    context.read<AlertsBloc>().add(AlertSelected(a));
                    context.push(AppRoutes.patientFile);
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Toutes les alertes du service en tableau (ordinateur).
class AlertTable extends StatelessWidget {
  const AlertTable({super.key, required this.alerts, required this.selectedId});

  final List<AlertItem> alerts;
  final String? selectedId;

  @override
  Widget build(BuildContext context) => AppTable(
    columns: const [
      AppTableColumn('Alerte', flex: 1.8),
      AppTableColumn('Patient', flex: 1.2),
      AppTableColumn('Lit'),
      AppTableColumn('Depuis'),
      AppTableColumn('Durée'),
      AppTableColumn('Prévenus', flex: 1.2),
    ],
    rows: [
      for (final a in alerts)
        AppTableRow(
          [
            Text.rich(
              TextSpan(
                children: [
                  if (a.urgent)
                    TextSpan(
                      text: '● ',
                      style: TextStyle(color: context.palette.urgent),
                    ),
                  TextSpan(text: a.title),
                ],
              ),
              style: context.text.tableCellBold,
            ),
            AppTableText(a.patient),
            BedNumber(a.bed),
            AppTableText(a.time, mono: true),
            AppTableText(a.duration, mono: true, bold: true, alert: a.urgent),
            AppTableText(a.notified),
          ],
          highlighted: a.id == selectedId,
          onTap: () => openAlert(context, a, navigate: false),
        ),
    ],
  );
}
