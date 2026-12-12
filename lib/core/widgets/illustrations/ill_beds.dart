import 'package:flutter/widgets.dart';

import '../../animations/loop/keyframes.dart';
import '../../animations/loop/loop_clock.dart';
import '../../animations/loop/loop_effects.dart';
import '../../animations/loop/loop_entrance.dart';
import '../../enums/enums.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import 'ill_parts.dart';

/// Illustration « Tous vos patients, lit par lit » : les lits apparaissent un
/// à un, le lit prioritaire bat, un toucher le choisit et la carte du patient
/// glisse en dessous. Données fictives.
class BedsIllustration extends StatelessWidget {
  const BedsIllustration({super.key, this.scale = 1, this.halo = true});

  final double scale;
  final bool halo;

  static const _beds = <(String, String?, PriorityTone?)>[
    ('A1', 'Standard', PriorityTone.standard),
    ('A2', 'À surveiller', PriorityTone.watch),
    ('A3', 'Prioritaire', PriorityTone.urgent),
    ('A4', null, null),
    ('A5', 'Standard', PriorityTone.standard),
    ('A6', 'À surveiller', PriorityTone.watch),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return IllustrationScene(
      scale: scale,
      halo: halo,
      children: [
        const IllGhosts(
          top: AppDimens.illCardInset,
          height: AppDimens.illBedsCardHeight,
        ),
        Positioned(
          left: AppDimens.illCardInset,
          right: AppDimens.illCardInset,
          top: AppDimens.illCardInset,
          child: IllCard(
            padding: const EdgeInsets.all(AppDimens.illCardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    IllIconBox(AppIcons.bed),
                    SizedBox(width: AppDimens.space10),
                    Flexible(
                      child: IllTitle(
                        title: 'Chirurgie',
                        subtitle: '18 patients · 6 lits libres',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.space12),
                for (var row = 0; row < 2; row++) ...[
                  if (row > 0) const SizedBox(height: AppDimens.space8),
                  Row(
                    children: [
                      for (var col = 0; col < 3; col++) ...[
                        if (col > 0) const SizedBox(width: AppDimens.space8),
                        Expanded(child: _tile(row * 3 + col)),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        Positioned(
          left: AppDimens.illTapLeft,
          top: AppDimens.illTapTop,
          child: _Tap(color: p.tapRipple),
        ),
        Positioned(
          left: AppDimens.illPatientCardInset,
          right: AppDimens.illPatientCardInset,
          top: AppDimens.illPatientCardTop,
          child: LoopEntrance(
            kind: LoopEntranceKind.rise,
            delay: 1.5,
            child: IllCard(
              height: AppDimens.illNoticeHeight,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.illCardPadding,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppDimens.avatar,
                    height: AppDimens.avatar,
                    decoration: AppShapes.box(color: p.surfaceTint),
                    alignment: Alignment.center,
                    child: Text('MK', style: t.illAvatar),
                  ),
                  const SizedBox(width: AppDimens.space10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mbala Kevin · A3', style: t.illTitle),
                        const SizedBox(height: AppDimens.space5),
                        Row(
                          children: [
                            const IllPriority(
                              'Prioritaire',
                              PriorityTone.urgent,
                            ),
                            const SizedBox(width: AppDimens.space6),
                            Flexible(
                              child: Text(
                                'non vu depuis 4 h 10',
                                style: t.illText.copyWith(
                                  color: p.urgent,
                                  fontWeight: t.illLabel.fontWeight,
                                ),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.visible,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tile(int k) {
    final (bed, label, tone) = _beds[k];
    return LoopEntrance(
      kind: LoopEntranceKind.pop,
      delay: 0.15 + k * 0.1,
      child: _BedTile(bed: bed, label: label, tone: tone),
    );
  }
}

class _BedTile extends StatelessWidget {
  const _BedTile({required this.bed, this.label, this.tone});

  final String bed;
  final String? label;
  final PriorityTone? tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    const padding = EdgeInsets.symmetric(
      horizontal: AppDimens.illBedTilePaddingH,
      vertical: AppDimens.space8,
    );
    if (label == null) {
      return _DashedBox(
        color: p.dotInactive,
        child: Container(
          height: AppDimens.illBedTileHeight,
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(bed, style: t.illBed.copyWith(color: p.inkSecondary)),
              Row(
                children: [
                  AppIcon(
                    AppIcons.add,
                    size: AppDimens.illFreeIcon,
                    color: p.inkSecondary,
                  ),
                  const SizedBox(width: AppDimens.space3),
                  Flexible(
                    child: Text(
                      'Libre',
                      style: t.illFree,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    final urgent = tone == PriorityTone.urgent;
    final tile = Container(
      height: AppDimens.illBedTileHeight,
      padding: padding,
      decoration: AppShapes.box(
        color: urgent ? p.urgentTint : p.surface,
        radius: AppDimens.radiusSm,
        borderColor: urgent ? p.urgent : p.line,
        borderWidth: urgent ? AppDimens.borderStrong : AppDimens.border,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(bed, style: t.illBed),
          // Comme la maquette : l'étiquette garde sa largeur, quitte à
          // déborder légèrement de la tuile.
          SizedBox(
            height: AppDimens.illMiniPriorityHeight,
            child: OverflowBox(
              minWidth: 0,
              maxWidth: double.infinity,
              alignment: Alignment.centerLeft,
              child: IllPriority(label!, tone!),
            ),
          ),
        ],
      ),
    );
    return urgent ? _Ring(color: p.urgent, child: tile) : tile;
  }
}

/// Contour en pointillé (lit libre).
class _DashedBox extends StatelessWidget {
  const _DashedBox({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: DashedBorderPainter(
      color: color,
      radius: AppDimens.radiusSm,
    ),
    child: child,
  );
}

/// Peint un contour en pointillé arrondi.
class DashedBorderPainter extends CustomPainter {
  DashedBorderPainter({
    required this.color,
    required this.radius,
    this.width = AppDimens.border,
  });

  final Color color;
  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, d + AppDimens.chartDashGap),
          paint,
        );
        d += AppDimens.chartDashGap + AppDimens.space3;
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) =>
      old.color != color || old.radius != radius || old.width != width;
}

/// Pulsation d'un lit prioritaire : un anneau rouge s'élargit et s'efface.
class _Ring extends StatelessWidget {
  const _Ring({required this.color, required this.child});

  final Color color;
  final Widget child;

  static const _ring = Keyframes([
    (0, 0),
    (0.7, 1),
    (1, 1),
  ], curve: Curves.ease);
  static const _alpha = 0.35;

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      period: 1.6,
      child: child,
      builder: (context, phase, child) {
        final r = _ring.at(phase);
        return DecoratedBox(
          decoration: ShapeDecoration(
            shape: AppShapes.squircle(AppDimens.radiusSm),
            shadows: [
              BoxShadow(
                color: color.withValues(alpha: _alpha * (1 - r)),
                spreadRadius: AppDimens.illRingSpread * r,
              ),
            ],
          ),
          child: child,
        );
      },
    );
  }
}

/// Toucher : un disque bleu ciel apparaît puis s'élargit en s'effaçant.
class _Tap extends StatelessWidget {
  const _Tap({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      period: 6,
      delay: 1.2,
      builder: (context, phase, _) => Opacity(
        opacity: LoopClock.isStill(context)
            ? 0
            : tapOpacity.at(phase).clamp(0.0, 1.0),
        child: Transform.scale(
          scale: tapScale.at(phase),
          child: Container(
            width: AppDimens.illTapSize,
            height: AppDimens.illTapSize,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
