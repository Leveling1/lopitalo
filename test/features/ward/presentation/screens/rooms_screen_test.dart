import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/features/ward/data/repositories/ward_repository_impl.dart';
import 'package:lopitalo/features/ward/domain/usecases/manage_ward_rooms.dart';
import 'package:lopitalo/features/ward/domain/usecases/ward_usecases.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/features/ward/presentation/screens/rooms_screen.dart';
import '../../../../support/clinic_stack.dart';
import '../../ward_test_stack.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Atkinson Hyperlegible Next')
      ..addFont(
        rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
      );
    await loader.load();
  });
  late ClinicStack s;
  late WardBloc bloc;
  setUp(() async {
    s = await ClinicStack.create();
    final r = WardRepositoryImpl(wardSource(s));
    bloc = WardBloc(
      getWardPlan: GetWardPlan(r, s.current),
      selectService: SelectWardService(r, s.current),
      selectBed: SelectWardBed(r, s.current),
      markSeen: MarkBedSeen(r, s.current),
      changeBed: ChangeBed(r, s.current),
      setAvailable: SetBedAvailable(r, s.current),
      addRoom: AddWardRoom(r, s.current),
      updateRoom: UpdateWardRoom(r, s.current),
      deleteRoom: DeleteWardRoom(r, s.current),
    )..add(const WardRequested());
    await bloc.stream.firstWhere((s) => s.data != null);
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  for (final width in [320.0, 800.0, 1440.0]) {
    testWidgets('salles sans débordement, largeur $width et texte agrandi', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1000);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const RoomsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Salle A'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.bySemanticsLabel('Modifier Salle A').first);
      await tester.pumpAndSettle();
      expect(find.text('Modifier la salle'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.widgetWithText(AppButton, 'Annuler'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(AppButton, 'Supprimer la salle').first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Supprimer Salle A ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(AppButton, 'Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('Salle A'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
