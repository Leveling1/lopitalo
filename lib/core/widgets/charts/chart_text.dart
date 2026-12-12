import 'package:flutter/painting.dart';

/// Ancrage horizontal d'un texte de graphique (comme `text-anchor` en SVG).
enum ChartAnchor { start, middle, end }

/// Écrit [text] avec sa ligne de base à [baseline], ancré en [x].
void paintChartText(
  Canvas canvas,
  String text,
  TextStyle style, {
  required double x,
  required double baseline,
  ChartAnchor anchor = ChartAnchor.start,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final ascent = painter.computeDistanceToActualBaseline(
    TextBaseline.alphabetic,
  );
  final dx = switch (anchor) {
    ChartAnchor.start => x,
    ChartAnchor.middle => x - painter.width / 2,
    ChartAnchor.end => x - painter.width,
  };
  painter.paint(canvas, Offset(dx, baseline - ascent));
  painter.dispose();
}

/// Trace un trait en pointillé de [a] à [b].
void paintDashedLine(
  Canvas canvas,
  Offset a,
  Offset b,
  Paint paint, {
  required double dash,
  required double gap,
}) {
  final total = (b - a).distance;
  if (total == 0) return;
  final dir = (b - a) / total;
  var d = 0.0;
  while (d < total) {
    final end = (d + dash).clamp(0, total).toDouble();
    canvas.drawLine(a + dir * d, a + dir * end, paint);
    d += dash + gap;
  }
}

/// Écrit un nombre à la française : virgule décimale.
String formatChartNumber(double v, int decimals) =>
    v.toStringAsFixed(decimals).replaceAll('.', ',');
