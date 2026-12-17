import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_services_screen.dart';

import '../../../../support/session_fixture.dart';
import '../../settings_test_stack.dart';

void main() {
  late SettingsTestStack stack;
  late SettingsBloc bloc;

  setUp(() async {
    stack = await SettingsTestStack.create();
    bloc = stack.bloc()..add(const SettingsRequested());
    await bloc.stream.firstWhere((s) => s.status == LoadStatus.success);
  });
  tearDown(() async {
    await bloc.close();
    await stack.dispose();
  });

  for (final size in [
    const Size(402, 874),
    const Size(834, 1194),
    const Size(1440, 1000),
  ]) {
    testWidgets('enregistre une rubrique du service sur $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        withSession(
          BlocProvider.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const SettingsServicesScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final service = bloc.state.data!.services.firstWhere(
        (s) => s.kind == 'care',
      );
      await tester.tap(find.text(service.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Suivis cliniques'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter une rubrique'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Rubrique fictive');
      final saved = bloc.stream.firstWhere(
        (s) =>
            s.data?.services
                .firstWhere((u) => u.id == service.id)
                .fields[ServiceFieldKind.followup]
                ?.any((f) => f.label == 'Rubrique fictive') ??
            false,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      await tester.runAsync(() => saved.timeout(const Duration(seconds: 15)));
      await tester.pumpAndSettle();

      expect(find.text('Rubrique fictive'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });
  }

  testWidgets('préremplit l’unité existante et enregistre sa modification', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 874);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withSession(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SettingsServicesScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final service = bloc.state.data!.services.firstWhere(
      (s) => s.kind == 'care',
    );
    await tester.tap(find.text(service.name));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Constantes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Température'));
    await tester.pumpAndSettle();
    final unit = find.byType(TextField).last;
    expect(tester.widget<TextField>(unit).controller!.text, '°C');
    await tester.enterText(unit, '°F');
    final saved = bloc.stream.firstWhere(
      (s) =>
          s.data?.services
              .firstWhere((u) => u.id == service.id)
              .fields[ServiceFieldKind.vital]
              ?.any((f) => f.code == 'temp' && f.unit == '°F') ??
          false,
    );
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    await tester.runAsync(() => saved.timeout(const Duration(seconds: 15)));
    await tester.pumpAndSettle();
    expect(find.text('°F'), findsOneWidget);
  });
}
