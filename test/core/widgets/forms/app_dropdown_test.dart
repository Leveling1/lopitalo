import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';

void main() {
  testWidgets(
    'recherche insensible aux accents, valeur complète et libellé RDC',
    (tester) async {
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AppDropdown(
              label: 'Pays',
              value: 'République démocratique du Congo',
              options: const [
                'République démocratique du Congo',
                'République du Congo',
                'Rwanda',
              ],
              optionLabel: (value) =>
                  value == 'République démocratique du Congo' ? 'RDC' : value,
              onChanged: (value) => selected = value,
            ),
          ),
        ),
      );
      expect(find.text('RDC'), findsOneWidget);
      await tester.tap(find.byType(AppDropdown));
      await tester.pumpAndSettle();
      Future<void> search(String query) async {
        await tester.enterText(find.byType(TextField), query);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
      }

      await search('republique');
      expect(find.text('Rwanda'), findsNothing);
      expect(find.text('République du Congo'), findsOneWidget);
      await search('introuvable');
      expect(find.text('Aucun résultat'), findsOneWidget);
      await search('rdc');
      expect(find.text('République du Congo'), findsNothing);
      await tester.tap(find.text('RDC').last);
      await tester.pumpAndSettle();
      expect(selected, 'République démocratique du Congo');
    },
  );
}
