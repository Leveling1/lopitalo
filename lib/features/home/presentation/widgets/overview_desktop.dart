import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/charts/horizontal_bars.dart';
import 'package:lopitalo/core/widgets/charts/paired_bar_chart.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/core/widgets/surfaces/chart_card.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

/// Vue d'ensemble de la direction sur ordinateur.
class OverviewDesktop extends StatelessWidget {
  const OverviewDesktop({super.key, required this.data});

  final HomeOverview data;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    const gap = SizedBox(width: AppDimens.space16);
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space32,
        vertical: AppDimens.space24,
      ),
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < data.kpis.length; i++) ...[
                if (i > 0) gap,
                Expanded(child: _Kpi(kpi: data.kpis[i])),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppDimens.space20),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 20,
                child: ChartCard(
                  title: 'Lits occupés par service',
                  question:
                      'Où peut-on encore admettre ? Barre pleine : lits '
                      'occupés ; chiffre bleu : lits libres.',
                  child: HorizontalBars(
                    entries: [
                      for (final s in data.occupancy)
                        BarEntry(
                          label: s.name,
                          ratio: s.ratio,
                          value: '${s.occupied}/${s.total}',
                          rest: '${s.free}',
                        ),
                    ],
                  ),
                ),
              ),
              gap,
              Expanded(
                flex: 25,
                child: ChartCard(
                  title: 'Admissions et sorties, 14 jours',
                  question:
                      "Le service se remplit-il plus vite qu'il ne se vide ?",
                  legend: ChartLegend(
                    items: [(p.ink, 'Admissions'), (p.brand, 'Sorties')],
                  ),
                  footnote: data.flow.summary,
                  child: PairedBarChart(
                    labels: data.flow.days,
                    first: data.flow.admissions,
                    second: data.flow.discharges,
                    semanticLabel:
                        'Admissions et sorties par jour sur 14 jours',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.space20),
        AppCard(
          style: AppCardStyle.outlined,
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space24,
            AppDimens.space16,
            AppDimens.space24,
            AppDimens.space8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Alertes en cours', style: t.item),
              const SizedBox(height: AppDimens.space8),
              AppTable(
                columns: const [
                  AppTableColumn('Lit'),
                  AppTableColumn('Patient', flex: 2),
                  AppTableColumn('Service', flex: 2),
                  AppTableColumn('Alerte', flex: 3),
                  AppTableColumn('Depuis', alignEnd: true),
                ],
                rows: [
                  for (final a in data.openAlerts)
                    AppTableRow([
                      BedNumber(a.bed),
                      AppTableText(a.patient, bold: true),
                      AppTableText(a.service),
                      AppTableText(a.alert),
                      AppTableText(a.since, mono: true, alert: true),
                    ]),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.kpi});

  final (HomeFigure, String?) kpi;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final (figure, detail) = kpi;
    return AppCard(
      style: AppCardStyle.outlined,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space20,
        vertical: AppDimens.kpiPaddingV,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(figure.label, style: t.subtitle),
          const SizedBox(height: AppDimens.space6),
          Text.rich(
            TextSpan(
              text: figure.value,
              children: [
                if (detail != null)
                  TextSpan(text: ' $detail', style: t.subtitle),
              ],
            ),
            style: figure.alert
                ? t.kpi.copyWith(color: context.palette.urgent)
                : t.kpi,
          ),
        ],
      ),
    );
  }
}
