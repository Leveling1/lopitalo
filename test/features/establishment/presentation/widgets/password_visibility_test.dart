import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';

void main() {
  testWidgets('affiche puis masque la vraie saisie sans la modifier', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: AppInput(obscure: true)),
      ),
    );
    await tester.enterText(find.byType(TextField), 'MotDePasseFictif42');
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
    await tester.tap(find.bySemanticsLabel('Afficher le mot de passe'));
    await tester.pumpAndSettle();
    var field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isFalse);
    expect(field.controller!.text, 'MotDePasseFictif42');
    await tester.tap(find.bySemanticsLabel('Masquer le mot de passe'));
    await tester.pumpAndSettle();
    field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);
    expect(field.controller!.text, 'MotDePasseFictif42');
  });
}
