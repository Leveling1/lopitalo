import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Une barre : libellé, part remplie, valeur et reste (en bleu lien).
class BarEntry {
  const BarEntry({
    required this.label,
    required this.ratio,
    required this.value,
    required this.rest,
  });

  final String label;

  /// Part remplie, de 0 à 1.
  final double ratio;

  /// Par exemple « 18/24 ».
  final String value;

  /// Par exemple « 6 » (lits libres).
  final String rest;
}

/// Barres horizontales : répond à « où reste-t-il de la place ? ».
class HorizontalBars extends StatelessWidget {
  const HorizontalBars({super.key, required this.entries});

  final List<BarEntry> entries;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Column(
      children: [
        for (final e in entries)
          Semantics(
            label: '${e.label} : ${e.value}, ${e.rest} libres',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppDimens.hbarRowPadding,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: AppDimens.hbarLabelWidth,
                    child: Text(e.label, style: t.bodyInk),
                  ),
                  const SizedBox(width: AppDimens.space12),
                  Expanded(child: _BarTrack(ratio: e.ratio)),
                  const SizedBox(width: AppDimens.space12),
                  SizedBox(
                    width: AppDimens.hbarValueWidth,
                    child: Text.rich(
                      TextSpan(
                        text: '${e.value} · ',
                        children: [
                          TextSpan(
                            text: e.rest,
                            style: t.barValue.copyWith(color: p.link),
                          ),
                        ],
                      ),
                      style: t.barValue,
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Rail d'une barre : squircle blanc à contour bleu clair, avec la part
/// remplie en squircle bleu marine posée à l'intérieur du contour (coins
/// concentriques, arrondis aux deux bouts).
class _BarTrack extends StatelessWidget {
  const _BarTrack({required this.ratio});

  /// Part remplie, de 0 à 1.
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: AppDimens.hbarTrackHeight,
      padding: const EdgeInsets.all(AppDimens.hbarInset),
      decoration: AppShapes.box(
        color: p.surface,
        radius: AppDimens.radiusSm,
        borderColor: p.line,
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: ratio.clamp(0, 1),
        heightFactor: 1,
        child: DecoratedBox(
          decoration: AppShapes.box(
            color: p.ink,
            radius: AppDimens.radiusSm - AppDimens.hbarInset,
          ),
        ),
      ),
    );
  }
}
