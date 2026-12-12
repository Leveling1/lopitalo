import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../app_motion.dart';

/// Horloge partagée d'une illustration animée en boucle.
///
/// Tous les éléments d'une même illustration lisent le même temps, comme les
/// animations CSS des maquettes (cycle de 6 s, chaque élément décalé par son
/// propre délai). Si le téléphone demande de réduire les animations,
/// l'horloge s'arrête sur l'image où tout est visible.
class LoopClock extends StatefulWidget {
  const LoopClock({
    super.key,
    required this.child,
    this.period = AppMotion.loop,
    this.stillAt = const Duration(milliseconds: 3000),
  });

  final Widget child;
  final Duration period;

  /// Moment affiché quand les animations sont réduites.
  final Duration stillAt;

  /// Temps écoulé, en secondes, depuis le début de l'animation.
  static ValueListenable<double> of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_LoopClockScope>();
    assert(scope != null, 'LoopClock introuvable au-dessus de ce widget.');
    return scope!.time;
  }

  /// Vrai si l'illustration est figée (animations réduites).
  static bool isStill(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LoopClockScope>()?.still ??
      true;

  @override
  State<LoopClock> createState() => _LoopClockState();
}

class _LoopClockState extends State<LoopClock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
  );
  final ValueNotifier<double> _time = ValueNotifier(0);
  bool _still = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => _time.value = _controller.value);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = AppMotion.reduced(context);
    if (still == _still && _controller.isAnimating) return;
    _still = still;
    _controller.stop();
    if (still) {
      _time.value = widget.stillAt.inMilliseconds / 1000;
    } else {
      // Le temps avance d'une seconde par seconde, sans fin.
      const hours = 24;
      _controller.value = 0;
      _controller.animateTo(
        hours * 3600,
        duration: const Duration(hours: hours),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _LoopClockScope(time: _time, still: _still, child: widget.child);
}

class _LoopClockScope extends InheritedWidget {
  const _LoopClockScope({
    required this.time,
    required this.still,
    required super.child,
  });

  final ValueNotifier<double> time;
  final bool still;

  @override
  bool updateShouldNotify(_LoopClockScope oldWidget) =>
      oldWidget.time != time || oldWidget.still != still;
}

/// Avancement (0 à 1) dans le cycle, pour un élément décalé de [delay] s.
///
/// Comme `animation-fill-mode: both` : avant son délai, l'élément reste sur
/// la première image du cycle.
double loopPhase(double time, double delay, double period) {
  if (time < delay) return 0;
  return ((time - delay) % period) / period;
}
