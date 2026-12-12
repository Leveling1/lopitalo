import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import 'chart_text.dart';

/// Événement placé sur la frise du séjour (opération…), en jours depuis
/// l'admission.
class StayEvent {
  const StayEvent(this.day, this.label);

  final double day;
  final String label;
}

/// Frise du séjour : jours écoulés en trait plein, jours restants en
/// pointillé, repère « aujourd'hui » en bleu.
class StayTimeline extends StatelessWidget {
  const StayTimeline({
    super.key,
    required this.startLabel,
    required this.endLabel,
    required this.todayLabel,
    required this.days,
    required this.today,
    this.events = const [],
  });

  /// Date d'admission (« 11/01 »).
  final String startLabel;

  /// Sortie prévue (« Sortie prévue 15/01 »).
  final String endLabel;

  /// Repère du jour (« Aujourd'hui · J+1 »).
  final String todayLabel;
  final int days;

  /// Position d'aujourd'hui, en jours depuis l'admission.
  final double today;
  final List<StayEvent> events;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Semantics(
      label: 'Séjour du $startLabel · $endLabel · $todayLabel',
      image: true,
      child: SizedBox(
        height: AppDimens.chartHeightStay,
        width: double.infinity,
        child: CustomPaint(
          painter: _StayPainter(
            timeline: this,
            done: p.chartLine,
            future: p.timelineFuture,
            today: p.link,
            surface: p.surface,
            caption: t.chartCaption,
            todayStyle: t.chartCaptionBold.copyWith(color: p.link),
            mono: t.chartLabel,
          ),
        ),
      ),
    );
  }
}

class _StayPainter extends CustomPainter {
  _StayPainter({
    required this.timeline,
    required this.done,
    required this.future,
    required this.today,
    required this.surface,
    required this.caption,
    required this.todayStyle,
    required this.mono,
  });

  final StayTimeline timeline;
  final Color done;
  final Color future;
  final Color today;
  final Color surface;
  final TextStyle caption;
  final TextStyle todayStyle;
  final TextStyle mono;

  // Lignes de base reprises de la maquette (frise de 74 de haut).
  static const _track = AppDimens.space28 + AppDimens.space2;
  static const _eventBaseline = AppDimens.space14;
  static const _todayBaseline = AppDimens.space56;
  static const _datesBaseline = AppDimens.chartHeightStay - AppDimens.space4;

  @override
  void paint(Canvas canvas, Size size) {
    final tl = timeline;
    const l = AppDimens.space8;
    final r = size.width - AppDimens.space8;
    double x(double d) => l + (r - l) * d / (tl.days - 1);

    canvas.drawLine(
      const Offset(l, _track),
      Offset(x(tl.today), _track),
      Paint()
        ..color = done
        ..strokeWidth = AppDimens.stayTrackWidth
        ..strokeCap = StrokeCap.round,
    );
    paintDashedLine(
      canvas,
      Offset(x(tl.today), _track),
      Offset(r, _track),
      Paint()
        ..color = future
        ..strokeWidth = AppDimens.borderStrong,
      dash: AppDimens.chartDashGap,
      gap: AppDimens.chartDash,
    );
    for (var d = 0; d < tl.days; d++) {
      canvas.drawLine(
        Offset(x(d.toDouble()), _track - AppDimens.stayTick),
        Offset(x(d.toDouble()), _track + AppDimens.stayTick),
        Paint()
          ..color = d <= tl.today ? done : future
          ..strokeWidth = AppDimens.borderStrong,
      );
    }
    for (final e in tl.events) {
      final c = Offset(x(e.day), _track);
      canvas.drawCircle(c, AppDimens.stayEventRadius, Paint()..color = surface);
      canvas.drawCircle(
        c,
        AppDimens.stayEventRadius,
        Paint()
          ..color = done
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppDimens.borderStrong,
      );
      paintChartText(
        canvas,
        e.label,
        caption,
        x: c.dx,
        baseline: _eventBaseline,
      );
    }
    final now = Offset(x(tl.today), _track);
    canvas.drawCircle(
      now,
      AppDimens.stayTodayRadius + AppDimens.stayTodayStroke / 2,
      Paint()..color = surface,
    );
    canvas.drawCircle(
      now,
      AppDimens.stayTodayRadius - AppDimens.stayTodayStroke / 2,
      Paint()..color = today,
    );
    paintChartText(
      canvas,
      tl.todayLabel,
      todayStyle,
      x: now.dx,
      baseline: _todayBaseline,
      anchor: ChartAnchor.middle,
    );
    paintChartText(canvas, tl.startLabel, mono, x: l, baseline: _datesBaseline);
    paintChartText(
      canvas,
      tl.endLabel,
      mono,
      x: r,
      baseline: _datesBaseline,
      anchor: ChartAnchor.end,
    );
  }

  @override
  bool shouldRepaint(_StayPainter old) => old.timeline != timeline;
}
