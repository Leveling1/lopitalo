import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'keyframes.dart';
import 'loop_clock.dart';

/// Construit un élément selon l'avancement (0 à 1) d'un cycle de [period]
/// secondes, décalé de [delay] secondes, lu sur le [LoopClock] voisin.
///
/// Sert aux effets propres à une illustration : pulsation d'une alarme,
/// ondes autour d'une cloche, toucher, paquet qui se déplace…
class LoopBuilder extends StatelessWidget {
  const LoopBuilder({
    super.key,
    required this.period,
    required this.builder,
    this.delay = 0,
    this.child,
  });

  final double period;
  final double delay;
  final Widget? child;
  final Widget Function(BuildContext context, double phase, Widget? child)
  builder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: LoopClock.of(context),
      child: child,
      builder: (context, t, child) =>
          builder(context, loopPhase(t, delay, period), child),
    );
  }
}

/// Balancement d'une cloche qui sonne (`obSwing`), en radians.
const Keyframes bellSwing = Keyframes([
  (0, 0),
  (0.04, 0),
  (0.06, 14 * math.pi / 180),
  (0.09, -12 * math.pi / 180),
  (0.12, 8 * math.pi / 180),
  (0.15, 0),
  (1, 0),
], curve: Curves.ease);

/// Apparition puis disparition d'un toucher (`obTap`) : opacité.
const Keyframes tapOpacity = Keyframes([
  (0, 0),
  (0.05, 1),
  (0.13, 0),
  (1, 0),
], curve: Curves.ease);

/// Apparition puis disparition d'un toucher (`obTap`) : échelle.
const Keyframes tapScale = Keyframes([
  (0, 0.4),
  (0.05, 1),
  (0.13, 1.5),
  (1, 1.5),
], curve: Curves.ease);
