import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../app_motion.dart';
import 'keyframes.dart';
import 'loop_clock.dart';

/// Manière dont un élément entre puis sort dans une illustration en boucle.
enum LoopEntranceKind {
  /// Monte en apparaissant (`obIn`).
  rise,

  /// Descend en apparaissant (`obDrop`).
  drop,

  /// Grossit en apparaissant, avec un léger rebond (`obPop`).
  pop,

  /// Arrive de la gauche (`obSide`).
  side,
}

/// Élément d'une illustration qui apparaît, reste, puis s'efface à chaque
/// cycle de [LoopClock], décalé de [delay] secondes.
class LoopEntrance extends StatelessWidget {
  const LoopEntrance({
    super.key,
    required this.kind,
    required this.child,
    this.delay = 0,
  });

  final LoopEntranceKind kind;
  final double delay;
  final Widget child;

  static const _period = 6.0;
  static const _rise = AppDimens.space14;
  static const _riseOut = -AppDimens.space6;
  static const _drop = -AppDimens.space18;
  static const _side = -AppDimens.space14;

  static const _opacity = Keyframes([
    (0, 0),
    (0.07, 1),
    (0.82, 1),
    (0.90, 0),
    (1, 0),
  ], curve: AppMotion.emphasized);

  static const _popOpacity = Keyframes([
    (0, 0),
    (0.06, 1),
    (0.82, 1),
    (0.90, 0),
    (1, 0),
  ], curve: AppMotion.emphasized);

  static const _riseY = Keyframes([
    (0, _rise),
    (0.07, 0),
    (0.82, 0),
    (0.90, _riseOut),
    (1, _riseOut),
  ], curve: AppMotion.emphasized);

  static const _dropY = Keyframes([
    (0, _drop),
    (0.07, 0),
    (1, 0),
  ], curve: AppMotion.emphasized);

  static const _sideX = Keyframes([
    (0, _side),
    (0.07, 0),
    (1, 0),
  ], curve: AppMotion.emphasized);

  static const _scale = Keyframes([
    (0, 0.8),
    (0.06, 1),
    (0.82, 1),
    (0.90, 0.96),
    (1, 0.96),
  ], curve: AppMotion.overshoot);

  @override
  Widget build(BuildContext context) {
    final time = LoopClock.of(context);
    return ValueListenableBuilder<double>(
      valueListenable: time,
      child: child,
      builder: (context, t, child) {
        final p = loopPhase(t, delay, _period);
        final opacity = (kind == LoopEntranceKind.pop ? _popOpacity : _opacity)
            .at(p)
            .clamp(0.0, 1.0);
        Widget out = child!;
        switch (kind) {
          case LoopEntranceKind.rise:
            out = Transform.translate(
              offset: Offset(0, _riseY.at(p)),
              child: out,
            );
          case LoopEntranceKind.drop:
            out = Transform.translate(
              offset: Offset(0, _dropY.at(p)),
              child: out,
            );
          case LoopEntranceKind.side:
            out = Transform.translate(
              offset: Offset(_sideX.at(p), 0),
              child: out,
            );
          case LoopEntranceKind.pop:
            out = Transform.scale(scale: _scale.at(p), child: out);
        }
        return Opacity(opacity: opacity, child: out);
      },
    );
  }
}
