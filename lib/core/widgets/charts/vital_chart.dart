import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import 'chart_text.dart';

/// Mesure de tension : systolique et diastolique.
class BloodPressure {
  const BloodPressure(this.systolic, this.diastolic);

  final int systolic;
  final int diastolic;
}

/// Seuil marqué d'un trait rouge pointillé (fièvre…).
class ChartThreshold {
  const ChartThreshold(this.value, this.label);

  final double value;
  final String label;
}

/// Courbe de surveillance d'une constante, sur le modèle des feuilles de
/// surveillance hospitalières :
/// - zone normale grisée ;
/// - seuil en pointillé rouge ;
/// - points hors norme en rouge, avec leur valeur ;
/// - dernière valeur écrite ;
/// - tension : un trait vertical de la diastolique à la systolique.
class VitalChart extends StatelessWidget {
  const VitalChart({
    super.key,
    required this.height,
    required this.min,
    required this.max,
    required this.normalLow,
    required this.normalHigh,
    required this.xLabels,
    this.values,
    this.pressures,
    this.ticks = const [],
    this.threshold,
    this.tickDecimals = 0,
    this.valueDecimals = 0,
    this.showXLabels = true,
    this.paddingLeft = AppDimens.space40,
    this.paddingRight = AppDimens.space16,
    this.paddingTop = AppDimens.space14,
    this.paddingBottom = AppDimens.space28,
    this.semanticLabel,
  }) : assert(values != null || pressures != null);

  final double height;
  final double min;
  final double max;

  /// Plage normale (zone grise). Pour la tension : la systolique.
  final double normalLow;
  final double normalHigh;

  /// Libellés de l'axe du temps ; une chaîne vide laisse un repère muet.
  final List<String> xLabels;
  final List<double>? values;
  final List<BloodPressure>? pressures;
  final List<double> ticks;
  final ChartThreshold? threshold;
  final int tickDecimals;
  final int valueDecimals;
  final bool showXLabels;
  final double paddingLeft;
  final double paddingRight;
  final double paddingTop;
  final double paddingBottom;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Semantics(
      label: semanticLabel,
      image: true,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _VitalChartPainter(
            chart: this,
            band: p.chartBand,
            grid: p.line,
            line: p.chartLine,
            alert: p.urgent,
            surface: p.surface,
            label: t.chartLabel,
            value: t.chartValue,
            caption: t.chartCaptionBold,
          ),
        ),
      ),
    );
  }
}

class _VitalChartPainter extends CustomPainter {
  _VitalChartPainter({
    required this.chart,
    required this.band,
    required this.grid,
    required this.line,
    required this.alert,
    required this.surface,
    required this.label,
    required this.value,
    required this.caption,
  });

  final VitalChart chart;
  final Color band;
  final Color grid;
  final Color line;
  final Color alert;
  final Color surface;
  final TextStyle label;
  final TextStyle value;
  final TextStyle caption;

  // Épaisseurs et rayons du dessin, repris des maquettes.
  static const _lineWidth = AppDimens.chartLineWidth;
  static const _pointRadius = AppDimens.chartPointRadius;
  static const _alertRadius = AppDimens.chartAlertRadius;
  static const _barWidth = AppDimens.chartBarWidth;
  static const _capWidth = AppDimens.chartCapWidth;
  static const _capHalf = AppDimens.chartCapHalf;

  @override
  void paint(Canvas canvas, Size size) {
    final c = chart;
    final left = c.paddingLeft;
    final iw = size.width - left - c.paddingRight;
    final ih = size.height - c.paddingTop - c.paddingBottom;
    final n = c.xLabels.length;
    double x(int k) => left + (n > 1 ? iw * k / (n - 1) : iw / 2);
    double y(double v) => c.paddingTop + ih * (c.max - v) / (c.max - c.min);

    canvas.drawRect(
      Rect.fromLTRB(left, y(c.normalHigh), left + iw, y(c.normalLow)),
      Paint()..color = band,
    );
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = AppDimens.borderThin;
    for (final tick in c.ticks) {
      canvas.drawLine(
        Offset(left, y(tick)),
        Offset(left + iw, y(tick)),
        gridPaint,
      );
      paintChartText(
        canvas,
        c.tickDecimals > 0
            ? formatChartNumber(tick, c.tickDecimals)
            : tick.round().toString(),
        label,
        x: left - AppDimens.space8,
        baseline: y(tick) + AppDimens.space4,
        anchor: ChartAnchor.end,
      );
    }
    final thr = c.threshold;
    if (thr != null) {
      paintDashedLine(
        canvas,
        Offset(left, y(thr.value)),
        Offset(left + iw, y(thr.value)),
        Paint()
          ..color = alert
          ..strokeWidth = AppDimens.border,
        dash: AppDimens.chartDash,
        gap: AppDimens.chartDashGap,
      );
      paintChartText(
        canvas,
        thr.label,
        caption.copyWith(color: alert),
        x: left + AppDimens.space6,
        baseline: y(thr.value) - AppDimens.space6,
      );
    }
    if (c.showXLabels) {
      for (var k = 0; k < n; k++) {
        if (c.xLabels[k].isEmpty) continue;
        paintChartText(
          canvas,
          c.xLabels[k],
          label,
          x: x(k),
          baseline: size.height - AppDimens.space8,
          anchor: ChartAnchor.middle,
        );
      }
    }
    if (c.pressures != null) {
      _paintPressures(canvas, c.pressures!, x, y);
    } else {
      _paintValues(canvas, c.values!, x, y);
    }
  }

  void _paintPressures(
    Canvas canvas,
    List<BloodPressure> bp,
    double Function(int) x,
    double Function(double) y,
  ) {
    for (var k = 0; k < bp.length; k++) {
      final s = bp[k].systolic.toDouble();
      final d = bp[k].diastolic.toDouble();
      final bad = s > chart.normalHigh || s < chart.normalLow;
      final color = bad ? alert : line;
      canvas.drawLine(
        Offset(x(k), y(s)),
        Offset(x(k), y(d)),
        Paint()
          ..color = color
          ..strokeWidth = _barWidth
          ..strokeCap = StrokeCap.round,
      );
      final cap = Paint()
        ..color = color
        ..strokeWidth = _capWidth
        ..strokeCap = StrokeCap.round;
      for (final v in [s, d]) {
        canvas.drawLine(
          Offset(x(k) - _capHalf, y(v)),
          Offset(x(k) + _capHalf, y(v)),
          cap,
        );
      }
    }
    final last = bp.last;
    paintChartText(
      canvas,
      '${last.systolic}/${last.diastolic}',
      value.copyWith(color: line),
      x: x(bp.length - 1) - AppDimens.space12,
      baseline: y(last.systolic.toDouble()) - AppDimens.space8,
      anchor: ChartAnchor.end,
    );
  }

  void _paintValues(
    Canvas canvas,
    List<double> vals,
    double Function(int) x,
    double Function(double) y,
  ) {
    final path = Path();
    for (var k = 0; k < vals.length; k++) {
      final o = Offset(x(k), y(vals[k]));
      k == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = _lineWidth,
    );
    for (var k = 0; k < vals.length; k++) {
      final v = vals[k];
      final o = Offset(x(k), y(v));
      final bad = v > chart.normalHigh || v < chart.normalLow;
      if (bad) {
        canvas.drawCircle(o, _alertRadius, Paint()..color = alert);
      } else {
        canvas.drawCircle(o, _pointRadius, Paint()..color = surface);
        canvas.drawCircle(
          o,
          _pointRadius,
          Paint()
            ..color = line
            ..style = PaintingStyle.stroke
            ..strokeWidth = _lineWidth,
        );
      }
      final isLast = k == vals.length - 1;
      if (bad || isLast) {
        paintChartText(
          canvas,
          formatChartNumber(v, chart.valueDecimals),
          value.copyWith(color: bad ? alert : line),
          x: o.dx + (isLast ? -AppDimens.space9 : 0),
          baseline: o.dy - AppDimens.space10,
          anchor: isLast ? ChartAnchor.end : ChartAnchor.middle,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_VitalChartPainter old) => old.chart != chart;
}
