import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Petite courbe d'évolution : zone normale grisée, points hors norme en
/// rouge. À n'afficher que s'il y a plusieurs mesures.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.normalLow,
    required this.normalHigh,
    required this.min,
    required this.max,
    this.width = AppDimens.sparkWidth,
    this.height = AppDimens.sparkHeight,
  });

  final List<double> values;
  final double normalLow;
  final double normalHigh;
  final double min;
  final double max;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(width, height),
        painter: _SparkPainter(
          chart: this,
          band: p.chartBand,
          line: p.chartLine,
          alert: p.urgent,
          surface: p.surface,
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter({
    required this.chart,
    required this.band,
    required this.line,
    required this.alert,
    required this.surface,
  });

  final Sparkline chart;
  final Color band;
  final Color line;
  final Color alert;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final c = chart;
    const inset = AppDimens.sparkInsetX;
    const top = AppDimens.sparkInsetY;
    final n = c.values.length;
    double x(int k) =>
        inset + (size.width - 2 * inset) * (n > 1 ? k / (n - 1) : 0.5);
    double y(double v) =>
        top + (size.height - 2 * top) * (c.max - v) / (c.max - c.min);

    canvas.drawRect(
      Rect.fromLTRB(0, y(c.normalHigh), size.width, y(c.normalLow)),
      Paint()..color = band,
    );
    final path = Path();
    for (var k = 0; k < n; k++) {
      k == 0
          ? path.moveTo(x(k), y(c.values[k]))
          : path.lineTo(x(k), y(c.values[k]));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppDimens.sparkStroke,
    );
    for (var k = 0; k < n; k++) {
      final v = c.values[k];
      final bad = v < c.normalLow || v > c.normalHigh;
      final o = Offset(x(k), y(v));
      final r = bad ? AppDimens.sparkDotAlert : AppDimens.sparkDot;
      canvas.drawCircle(o, r, Paint()..color = bad ? alert : surface);
      canvas.drawCircle(
        o,
        r,
        Paint()
          ..color = bad ? alert : line
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppDimens.sparkDotStroke,
      );
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.chart != chart;
}
