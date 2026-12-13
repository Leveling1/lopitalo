import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_date_time_input.dart';

void main() {
  testWidgets(
    'sélectionne une date et une heure sans modifier la valeur en cas d’annulation',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(402, 874);
      addTearDown(tester.view.reset);
      DateTime? selected;
      final initial = DateTime(2027, 1, 3, 10, 30);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('fr'),
          supportedLocales: const [Locale('fr')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AppDateTimeInput(
                value: selected,
                initialValue: initial,
                onChanged: (date) => setState(() => selected = date),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Date et heure'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.tap(find.text('Valider'));
      await tester.pumpAndSettle();
      final dialog = tester.widget<TimePickerDialog>(
        find.byType(TimePickerDialog),
      );
      expect(dialog.initialTime, const TimeOfDay(hour: 10, minute: 30));
      final localization = MaterialLocalizations.of(
        tester.element(find.byType(TimePickerDialog)),
      );
      await tester.tap(find.byTooltip(localization.inputTimeModeButtonLabel));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '16');
      await tester.enterText(find.byType(TextField).at(1), '45');
      await tester.tap(find.text('Valider'));
      await tester.pumpAndSettle();
      expect(selected, DateTime(2027, 1, 15, 16, 45));
      await tester.tap(find.textContaining('15/01'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.tap(find.text('Valider'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(selected, DateTime(2027, 1, 15, 16, 45));
      expect(tester.takeException(), isNull);
    },
  );
}
