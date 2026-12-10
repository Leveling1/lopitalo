import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/splash/presentation/screens/splash_screen.dart';
import 'package:lopitalo/features/splash/presentation/widgets/splash_animation_painter.dart';

const _nextKey = Key('next');

Widget _app({Future<void>? ready}) => MaterialApp(
      home: SplashScreen(
        ready: ready,
        next: (_) => const Scaffold(key: _nextKey),
      ),
    );

double _animationTime(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: find.byType(SplashScreen), matching: find.byType(CustomPaint)),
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
  testWidgets('joue l\'animation puis passe à l\'écran suivant en fondu', (tester) async {
    await tester.pumpWidget(_app());
    expect(_animationTime(tester), 0);

    await _play(tester, const Duration(milliseconds: 1400));
    expect(find.byKey(_nextKey), findsNothing, reason: 'animation encore en cours');

    await _play(tester, const Duration(milliseconds: 200)); // fin de l'animation
    await _play(tester, SplashScreen.fadeOut);
    await tester.pumpAndSettle();
    expect(find.byKey(_nextKey), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('se met en pause quand l\'affichage bloque, au lieu de sauter à la fin', (tester) async {
    await tester.pumpWidget(_app());
    await _play(tester, const Duration(milliseconds: 100));
    final before = _animationTime(tester);

    // Le téléphone ne produit aucune image pendant 2 s (démarrage à froid,
    // écran de démarrage d'Android encore affiché…).
    await tester.pump(const Duration(seconds: 2));
    expect(_animationTime(tester) - before, lessThanOrEqualTo(SplashScreen.maxFrameStepMs));
    expect(find.byKey(_nextKey), findsNothing);
  });

  testWidgets('attend la fin de l\'initialisation si elle est plus longue', (tester) async {
    final ready = Completer<void>();
    await tester.pumpWidget(_app(ready: ready.future));
    await _play(tester, const Duration(seconds: 3));
    expect(_animationTime(tester), SplashTimeline.end);
    expect(find.byKey(_nextKey), findsNothing);

    ready.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(_nextKey), findsOneWidget);
  });

  testWidgets('avec « réduire les animations », montre le nom sans mouvement', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(_app());
    expect(_animationTime(tester), SplashTimeline.end);

    await tester.pump(SplashScreen.reducedMotionHold);
    await tester.pumpAndSettle();
    expect(find.byKey(_nextKey), findsOneWidget);
  });
}
