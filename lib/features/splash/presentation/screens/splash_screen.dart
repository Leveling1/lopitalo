import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../../../core/themes/app_colors.dart';
import '../widgets/splash_animation_painter.dart';

/// Écran de démarrage animé : le monogramme Lo, centré sur fond bleu ciel,
/// se transforme en « Lopitalo », puis l'app apparaît en fondu.
///
/// Il prend le relais de l'écran natif (même fond, même glyphe, même taille),
/// donc sans coupure visible.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next, this.ready});

  /// Écran affiché après l'animation.
  final WidgetBuilder next;

  /// Initialisation à attendre avant de quitter l'écran (base locale…).
  /// L'animation n'est jamais coupée ; si l'initialisation est plus longue,
  /// le nom reste affiché jusqu'à la fin.
  final Future<void>? ready;

  static const Duration fadeOut = Duration(milliseconds: 400);

  /// Avec « réduire les animations » : temps d'affichage du nom, sans mouvement.
  static const Duration reducedMotionHold = Duration(milliseconds: 600);

  /// Avance maximale de l'animation entre deux images, en ms.
  ///
  /// Au démarrage, le téléphone peut bloquer l'affichage plusieurs centaines de
  /// millisecondes (chargement, écran de démarrage d'Android 12+ encore
  /// affiché par-dessus). Sans cette limite, l'animation continuerait en
  /// cachette et on n'en verrait que la fin ; avec, elle se met en pause.
  static const double maxFrameStepMs = 50;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(0);
  late final SplashAnimationPainter _painter = SplashAnimationPainter(time: _time);
  late final Ticker _ticker;
  final Completer<void> _played = Completer();
  Duration _lastTick = Duration.zero;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _time.value = SplashTimeline.end;
      Future<void>.delayed(SplashScreen.reducedMotionHold).then((_) {
        if (!_played.isCompleted) _played.complete();
      });
    } else {
      // On ne démarre qu'une fois la première image affichée.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ticker.start();
      });
    }
    _leaveWhenDone(reduceMotion: reduceMotion);
  }

  void _onTick(Duration elapsed) {
    final stepMs = (elapsed - _lastTick).inMicroseconds / 1000;
    _lastTick = elapsed;
    _time.value = math.min(
      SplashTimeline.end,
      _time.value + math.min(stepMs, SplashScreen.maxFrameStepMs),
    );
    if (_time.value >= SplashTimeline.end) {
      _ticker.stop();
      _played.complete();
    }
  }

  Future<void> _leaveWhenDone({required bool reduceMotion}) async {
    await Future.wait([_played.future, widget.ready ?? Future<void>.value()]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: reduceMotion ? Duration.zero : SplashScreen.fadeOut,
        pageBuilder: (context, _, _) => widget.next(context),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    _painter.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Icônes de la barre d'état en blanc sur le bleu.
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
        color: AppColors.sky,
        child: Semantics(
          label: 'Lopitalo',
          image: true,
          child: CustomPaint(size: Size.infinite, painter: _painter),
        ),
      ),
    );
  }
}
