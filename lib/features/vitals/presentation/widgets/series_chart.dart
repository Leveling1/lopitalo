import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/charts/vital_chart.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';

/// Courbe d'une constante, telle que la décrit sa série.
///
/// [sheet] : ligne de la feuille de surveillance (graduations réduites,
/// seuil court).
class SeriesChart extends StatelessWidget {
  const SeriesChart({
    super.key,
    required this.series,
    required this.xLabels,
    required this.height,
    this.sheet = false,
    this.showXLabels = true,
  });

  final VitalSeries series;
  final List<String> xLabels;
  final double height;
  final bool sheet;
  final bool showXLabels;

  @override
  Widget build(BuildContext context) {
    final s = series;
    final pressure = s.pressures != null;
    final label = sheet ? s.sheetThresholdLabel : s.thresholdLabel;
    return VitalChart(
      height: height,
      min: s.min,
      max: s.max,
      normalLow: s.normalLow,
      normalHigh: s.normalHigh,
      xLabels: s.measuredTimes ?? xLabels,
      values: s.values,
      pressures: pressure
          ? [for (final (sys, dia) in s.pressures!) BloodPressure(sys, dia)]
          : null,
      ticks: sheet ? s.sheetTicks : s.ticks,
      threshold: s.threshold == null || label == null
          ? null
          : ChartThreshold(s.threshold!, label),
      valueDecimals: s.decimals,
      showXLabels: showXLabels,
      paddingLeft: pressure && !sheet
          ? AppDimens.vitalPressureLeft
          : AppDimens.vitalChartLeft,
      paddingBottom: sheet && showXLabels
          ? AppDimens.sheetLastBottom
          : sheet
          ? AppDimens.space14
          : AppDimens.space28,
      semanticLabel: '${s.name}, ${s.unit}',
    );
  }
}

/// Feuille de surveillance : chaque constante sur sa ligne, toutes alignées
/// sur la même échelle de temps.
class ObservationSheet extends StatelessWidget {
  const ObservationSheet({
    super.key,
    required this.data,
    this.rowHeight = AppDimens.sheetRowHeight,
  });

  final VitalsData data;
  final double rowHeight;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final series = data.series;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < series.length; i++)
          Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: p.line, width: AppDimens.borderThin),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: AppDimens.sheetLabelWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.space16,
                      AppDimens.space0,
                      AppDimens.space12,
                      AppDimens.space0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(series[i].name, style: t.tableCellBold),
                        Text(series[i].range, style: t.caption),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SeriesChart(
                    series: series[i],
                    xLabels: data.sheetXLabels,
                    sheet: true,
                    showXLabels:
                        series[i].measuredTimes != null ||
                        i == series.length - 1,
                    height: series[i].pressures != null
                        ? rowHeight + AppDimens.sheetPressureExtra
                        : i >= 3
                        ? rowHeight - AppDimens.sheetShortDelta
                        : rowHeight,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
