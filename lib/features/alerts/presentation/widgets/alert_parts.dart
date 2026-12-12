import 'package:flutter/widgets.dart';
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
import 'package:lopitalo/core/widgets/overlays/heads_up_alarm.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';

/// Icône de chaque type d'alerte.
AppIcons alertIcon(AlertKind kind) => switch (kind) {
  AlertKind.notSeen => AppIcons.clock,
  AlertKind.urgentExam => AppIcons.bell,
  AlertKind.result => AppIcons.lab,
  AlertKind.dischargeOverdue => AppIcons.calendar,
  AlertKind.reminder => AppIcons.bell,
};

/// Ouvre l'écran lié à une alerte.
void openAlert(BuildContext context, AlertsData data, AlertItem a) =>
    switch (a.kind) {
      AlertKind.notSeen => HeadsUpAlarm.show(
        context,
        title: data.headsUpTitle,
        detail: data.headsUpDetail,
      ),
      AlertKind.urgentExam => context.push(AppRoutes.alertReminder),
      AlertKind.result => context.push(AppRoutes.labResult),
      AlertKind.reminder => context.push(AppRoutes.alertNew),
      _ => context.push(AppRoutes.patientFile),
    };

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
                AppButton(
                  label: 'Marquer « vu »',
                  size: AppButtonSize.small,
                  compact: true,
                  onPressed: () {},
                ),
                const SizedBox(width: AppDimens.space8),
                AppButton(
                  label: 'Ouvrir',
                  size: AppButtonSize.small,
                  style: AppButtonStyle.secondary,
                  compact: true,
                  onPressed: () => context.push(AppRoutes.patientFile),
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
  const AlertDetail({super.key, required this.data});

  final AlertsData data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return ListView(
      padding: const EdgeInsets.all(AppDimens.space24),
      children: [
        Row(
          children: [
            const IconBox(
              AppIcons.clock,
              size: AppDimens.avatar,
              tone: IconBoxTone.urgent,
            ),
            const SizedBox(width: AppDimens.space12),
            Expanded(child: Text(data.detailTitle, style: t.headlineSmall)),
          ],
        ),
        const SizedBox(height: AppDimens.space16),
        KeyValueList(
          items: [
            KeyValue('Patient', data.detailPatient),
            KeyValue(
              'Priorité',
              data.detailPriority,
              child: PriorityTag(
                label: data.detailPriority,
                tone: data.detailTone,
                size: PriorityTagSize.small,
              ),
            ),
            KeyValue('Dernière visite', data.detailLastVisit, mono: true),
            KeyValue('Seuil', data.detailThreshold),
            KeyValue('Prévenus', data.detailNotified),
          ],
        ),
        const SizedBox(height: AppDimens.space16),
        Row(
          children: [
            Expanded(
              child: AppButton(label: 'Marquer « vu »', onPressed: () {}),
            ),
            const SizedBox(width: AppDimens.space12),
            Expanded(
              child: AppButton(
                label: 'Ouvrir la fiche',
                style: AppButtonStyle.secondary,
                onPressed: () => context.push(AppRoutes.patientFile),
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
  const AlertTable({super.key, required this.data});

  final AlertsData data;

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
      for (final (i, a) in data.table.indexed)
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
          highlighted: i == 0,
          onTap: () => openAlert(context, data, a),
        ),
    ],
  );
}
