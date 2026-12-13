import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/series_chart.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/vitals_table.dart';

/// Une constante à la fois (téléphone) : puces, grande courbe, valeurs.
class SeriesView extends StatefulWidget {
  const SeriesView({super.key, required this.data});

  final VitalsData data;

  @override
  State<SeriesView> createState() => _SeriesViewState();
}

class _SeriesViewState extends State<SeriesView> {
  /// Constante affichée (état visuel).
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final data = widget.data;
    // Ordre de la maquette : température, tension, pouls, SpO₂.
    final chips = [0, 2, 1, 3].where((i) => i < data.series.length).toList();
    final s = data.series[_index];
    final pressure = s.pressures != null;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppDimens.space16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space16,
            AppDimens.space16,
            AppDimens.space16,
            AppDimens.space0,
          ),
          child: Row(
            children: [
              for (final i in chips) ...[
                if (i != chips.first) const SizedBox(width: AppDimens.space8),
                AppChip(
                  label: data.series[i].shortName,
                  selected: i == _index,
                  onTap: () => setState(() => _index = i),
                ),
              ],
            ],
          ),
        ),
        SectionHeader(title: '${s.name} · 48 h', meta: s.unit),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space8),
          child: SeriesChart(
            series: s,
            xLabels: data.xLabels,
            height: pressure
                ? AppDimens.vitalPressureHeight
                : AppDimens.vitalChartHeight,
          ),
        ),
        if (s.note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space16,
              AppDimens.space4,
              AppDimens.space16,
              AppDimens.space0,
            ),
            child: Text(s.note!, style: t.caption),
          ),
        if (pressure) ...[
          SectionHeader(title: 'Dernière mesure', meta: data.readingTime),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
            child: Row(
              children: [
                Expanded(child: Text(data.lastPressure, style: t.item)),
                Text(data.lastPressureFlag, style: t.subtitle),
              ],
            ),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space8,
              AppDimens.space8,
              AppDimens.space8,
              AppDimens.space0,
            ),
            child: VitalsTable(data: data, rows: 3, only: _index),
          ),
      ],
    );
  }
}
