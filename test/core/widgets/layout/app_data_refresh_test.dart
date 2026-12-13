import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/app_data_refresh.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';

void main() {
  for (final width in [390.0, 820.0, 1440.0]) {
    testWidgets('bouton et tirage actualisent une liste courte à $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var calls = 0;
      await tester.pumpWidget(
        AppRefreshScope(
          refresh: () async {
            calls++;
          },
          busy: false,
          message: 'Données à jour',
          child: MaterialApp(
            theme: AppTheme.light,
            home: AppPage(
              body: ListView(children: const [Text('Chambre fictive')]),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(AppIconButton));
      await tester.pumpAndSettle();
      expect(calls, 1);
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'une page de consultation avec pied de page peut être actualisée',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        AppRefreshScope(
          refresh: () async {
            calls++;
          },
          busy: false,
          message: 'Actualiser les données',
          child: MaterialApp(
            theme: AppTheme.light,
            home: AppPage(
              refreshable: true,
              footer: const Text('Retour des actions'),
              body: ListView(children: const [Text('Chambre fictive')]),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(AppIconButton));
      await tester.pumpAndSettle();
      expect(calls, 1);
    },
  );
}
