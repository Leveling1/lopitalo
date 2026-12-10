import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/splash/presentation/screens/splash_screen.dart';
import 'package:lopitalo/features/splash/presentation/widgets/splash_animation_painter.dart';

/// Nombre d'appels à `onFinished` depuis le dernier `_app()`.
int _finished = 0;

Widget _app({Future<void>? ready}) {
  _finished = 0;
  return MaterialApp(
    home: SplashScreen(ready: ready, onFinished: () => _finished++),
  );
}

double _animationTime(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(SplashScreen),
      matching: find.byType(CustomPaint),
    ),
  );
  return (paint.painter! as SplashAnimationPainter).time.value;
}

/// Avance de [duration] à 60 images par seconde, comme un téléphone fluide.
Future<void> _play(WidgetTester tester, Duration duration) async {
  const frame = Duration(microseconds: 16667);
  for (var t = Duration.zero; t < duration; t += frame) {
    await tester.pump(frame);
  }
}

void main() {
  testWidgets('joue l\'animation puis signale la fin, une seule fois', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    expect(_animationTime(tester), 0);

    await _play(tester, const Duration(milliseconds: 1400));
    expect(_finished, 0, reason: 'animation encore en cours');

    await _play(
      tester,
      const Duration(milliseconds: 200),
    ); // fin de l'animation
    await tester.pumpAndSettle();
    expect(_finished, 1);
  });

  testWidgets(
    'se met en pause quand l\'affichage bloque, au lieu de sauter à la fin',
    (tester) async {
      await tester.pumpWidget(_app());
      await _play(tester, const Duration(milliseconds: 100));
      final before = _animationTime(tester);

      // Le téléphone ne produit aucune image pendant 2 s (démarrage à froid,
      // écran de démarrage d'Android encore affiché…).
      await tester.pump(const Duration(seconds: 2));
      expect(
        _animationTime(tester) - before,
        lessThanOrEqualTo(SplashScreen.maxFrameStepMs),
      );
      expect(_finished, 0);
    },
  );

  testWidgets('attend la fin de l\'initialisation si elle est plus longue', (
    tester,
  ) async {
    final ready = Completer<void>();
    await tester.pumpWidget(_app(ready: ready.future));
    await _play(tester, const Duration(seconds: 3));
    expect(_animationTime(tester), SplashTimeline.end);
    expect(_finished, 0);

    ready.complete();
    await tester.pumpAndSettle();
    expect(_finished, 1);
  });

  testWidgets(
    'ne plante pas si la fenêtre a une taille nulle (premier affichage Android)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox.shrink(child: SplashScreen(onFinished: () {})),
          ),
        ),
      );
      await _play(tester, const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('avec « réduire les animations », montre le nom sans mouvement', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(_app());
    expect(_animationTime(tester), SplashTimeline.end);

    await tester.pump(SplashScreen.reducedMotionHold);
    await tester.pumpAndSettle();
    expect(_finished, 1);
  });
}
