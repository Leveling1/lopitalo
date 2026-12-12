import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import 'chart_text.dart';

/// Barres par paires, jour par jour (admissions en bleu marine, sorties en
/// bleu ciel) : le service se remplit-il plus vite qu'il ne se vide ?
class PairedBarChart extends StatelessWidget {
  const PairedBarChart({
    super.key,
    required this.labels,
    required this.first,
    required this.second,
    this.ticks = const [0, 4, 8],
    this.semanticLabel,
  });

  final List<String> labels;
  final List<int> first;
  final List<int> second;
  final List<int> ticks;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: AppDimens.flowChartWidth / AppDimens.flowChartHeight,
        child: CustomPaint(
          painter: _PairedPainter(
            labels: labels,
            first: first,
            second: second,
            ticks: ticks,
            firstColor: p.ink,
            secondColor: p.brand,
            grid: p.line,
            label: t.chartLabel,
          ),
        ),
      ),
    );
  }
}

/// Légende : un carré de couleur et son nom.
class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.items});

  final List<(Color, String)> items;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppDimens.space18,
    children: [
      for (final (color, label) in items)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppDimens.legendSwatch,
              height: AppDimens.legendSwatch,
              decoration: AppShapes.box(
                color: color,
                radius: AppDimens.legendRadius,
              ),
            ),
            const SizedBox(width: AppDimens.space6),
            Text(label, style: context.text.caption),
          ],
        ),
    ],
  );
}

class _PairedPainter extends CustomPainter {
  _PairedPainter({
    required this.labels,
    required this.first,
    required this.second,
    required this.ticks,
    required this.firstColor,
    required this.secondColor,
    required this.grid,
    required this.label,
  });

  final List<String> labels;
  final List<int> first;
  final List<int> second;
  final List<int> ticks;
  final Color firstColor;
  final Color secondColor;
  final Color grid;
  final TextStyle label;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / AppDimens.flowChartWidth;
    canvas.save();
    canvas.scale(k);
    const base = AppDimens.flowChartBase;
    const unit = AppDimens.flowChartUnit;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = AppDimens.borderThin;
    for (final v in ticks) {
      final y = base - v * unit;
      canvas.drawLine(
        Offset(AppDimens.flowChartAxisLeft, y),
        Offset(AppDimens.flowChartAxisRight, y),
        gridPaint,
      );
      paintChartText(
        canvas,
        '$v',
        label,
        x: AppDimens.flowChartLabelX,
        baseline: y + AppDimens.flowChartLabelShift,
        anchor: ChartAnchor.end,
      );
    }
    const radius = Radius.circular(AppDimens.flowChartBarRadius);
    void bar(double x, int v, Color c) {
      final h = v * unit;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, base - h, AppDimens.flowChartBar, h),
          radius,
        ),
        Paint()..color = c,
      );
    }

    for (var i = 0; i < first.length; i++) {
      final x = AppDimens.flowChartLeft + i * AppDimens.flowChartStep;
      bar(x, first[i], firstColor);
      bar(
        x + AppDimens.flowChartBar + AppDimens.flowChartPairGap,
        second[i],
        secondColor,
      );
      if (i < labels.length && labels[i].isNotEmpty) {
        paintChartText(
          canvas,
          labels[i],
          label,
          x: x + AppDimens.flowChartBar + AppDimens.flowChartPairGap / 2,
          baseline: AppDimens.flowChartTickY,
          anchor: ChartAnchor.middle,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PairedPainter old) =>
      old.first != first || old.second != second || old.grid != grid;
}
