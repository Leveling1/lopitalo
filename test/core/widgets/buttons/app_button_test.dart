import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/wizard_footer.dart';

void main() {
  Future<void> pumpButton(WidgetTester tester, Widget button) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: Center(child: button)),
        ),
      );

  for (final style in AppButtonStyle.values) {
    for (final size in AppButtonSize.values) {
      testWidgets('$style / $size : chargement stable et appuis bloqués', (
        tester,
      ) async {
        var calls = 0;
        AppButton button(bool loading) => AppButton(
          label: 'Enregistrer',
          icon: AppIcons.checkCircle,
          style: style,
          size: size,
          isLoading: loading,
          onPressed: () => calls++,
        );

        await pumpButton(tester, button(false));
        final initialSize = tester.getSize(find.byType(AppButton));
        await tester.tap(find.byType(AppButton));
        await tester.pumpAndSettle();
        expect(calls, 1);

        await pumpButton(tester, button(true));
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(tester.getSize(find.byType(AppButton)), initialSize);
        await tester.tap(find.byType(AppButton));
        await tester.pump();
        expect(calls, 1);

        await pumpButton(tester, button(false));
        await tester.pumpAndSettle();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.tap(find.byType(AppButton));
        expect(calls, 2);
      });
    }
  }

  for (final style in AppButtonStyle.values) {
    testWidgets('$style : retour visuel pendant l’appui sans animation', (
      tester,
    ) async {
      var calls = 0;
      await pumpButton(
        tester,
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: AppButton(
            label: 'Action',
            style: style,
            onPressed: () => calls++,
          ),
        ),
      );
      final surface = find.descendant(
        of: find.byType(AppButton),
        matching: find.byType(AnimatedContainer),
      );
      Color? background() =>
          (tester.widget<AnimatedContainer>(surface).decoration
                  as ShapeDecoration)
              .color;
      final idle = background();
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppButton)),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(background(), isNot(idle));
      expect(calls, 0);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(background(), idle);
      expect(calls, 1);
    });
  }

  testWidgets('chargement annoncé comme bouton indisponible', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpButton(
      tester,
      AppButton(label: 'Envoyer', isLoading: true, onPressed: () {}),
    );
    expect(
      tester.getSemantics(find.byType(AppButton)),
      matchesSemantics(
        label: 'Envoyer',
        value: 'Chargement en cours',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        isLiveRegion: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('sans callback les trois types de boutons sont désactivés', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final button in <Widget>[
      const AppButton(label: 'Action'),
      const AppIconButton(icon: AppIcons.checkCircle, label: 'Action'),
      const AppLinkButton(label: 'Action'),
    ]) {
      await pumpButton(tester, button);
      expect(
        tester.getSemantics(find.byWidget(button)),
        matchesSemantics(
          label: 'Action',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      expect(find.byType(GestureDetector), findsNothing);
    }
    semantics.dispose();
  });

  testWidgets('le pied bloque suivant et retour pendant la sauvegarde', (
    tester,
  ) async {
    var next = 0;
    var back = 0;
    await pumpButton(
      tester,
      WizardFooter(
        label: 'Admettre',
        isLoading: true,
        onNext: () => next++,
        onBack: () => back++,
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(AppButton));
    await tester.tap(find.byType(AppLinkButton));
    expect(next, 0);
    expect(back, 0);
  });
}
