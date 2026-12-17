import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/settings/domain/entities/security_advice.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_about_screen.dart';

void main() {
  for (final size in [
    const Size(360, 640),
    const Size(834, 1194),
    const Size(1440, 1000),
  ]) {
    for (final reduced in [true, false]) {
      testWidgets('À propos : tous les conseils sont lisibles sur $size '
          '(animations réduites : $reduced)', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: reduced,
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: const SettingsAboutScreen(),
          ),
        );
        // Illustrations en boucle : pas de pumpAndSettle.
        await tester.pump(const Duration(seconds: 1));
        for (final advice in SecurityAdvice.all) {
          await tester.scrollUntilVisible(
            find.text(advice.title),
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump(const Duration(milliseconds: 700));
          expect(find.text(advice.title), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  test('aucun terme technique de protection dans les textes', () {
    final words = [
      for (final a in SecurityAdvice.all) '${a.title} ${a.text} ${a.gesture}',
      SecurityAdvice.intro,
    ].join(' ').toLowerCase();
    for (final term in ['chiffr', 'clé', 'crypt', 'signature', 'jeton']) {
      expect(words, isNot(contains(term)));
    }
  });
}
