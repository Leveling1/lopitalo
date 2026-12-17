import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';

void main() {
  Future<void> pumpForm(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(
        body: Column(
          children: [
            AppInput(placeholder: 'Nom'),
            AppInput(placeholder: 'Mot de passe', obscure: true),
            SizedBox(height: 200, child: Center(child: Text('Ailleurs'))),
          ],
        ),
      ),
    ),
  );

  EditableText field(WidgetTester tester, int i) =>
      tester.widget<EditableText>(find.byType(EditableText).at(i));

  testWidgets('Entrée passe au champ suivant, puis ferme le clavier', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    expect(field(tester, 0).focusNode.hasFocus, isTrue);
    expect(field(tester, 0).textInputAction, TextInputAction.next);

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(field(tester, 1).focusNode.hasFocus, isTrue);

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(field(tester, 0).focusNode.hasFocus, isFalse);
    expect(field(tester, 1).focusNode.hasFocus, isFalse);
  });

  testWidgets('toucher hors du champ ferme le clavier, pas l’œil', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(find.byType(TextField).last);
    await tester.pump();
    expect(field(tester, 1).focusNode.hasFocus, isTrue);

    await tester.tap(find.bySemanticsLabel('Afficher le mot de passe'));
    await tester.pump();
    expect(field(tester, 1).focusNode.hasFocus, isTrue);

    await tester.tap(find.text('Ailleurs'));
    await tester.pump();
    expect(field(tester, 1).focusNode.hasFocus, isFalse);
  });

  testWidgets('les marges de la case ouvrent le champ, même d’un champ à '
      'l’autre', (tester) async {
    await pumpForm(tester);
    final second = tester.getRect(find.byType(AppInput).last);
    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    await tester.tapAt(second.topCenter + const Offset(0, 4));
    await tester.pump();
    expect(field(tester, 1).focusNode.hasFocus, isTrue);
    await tester.tapAt(second.bottomCenter - const Offset(0, 4));
    await tester.pump();
    expect(field(tester, 1).focusNode.hasFocus, isTrue);
  });
}
