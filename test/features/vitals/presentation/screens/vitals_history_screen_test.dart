import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import 'package:lopitalo/features/vitals/data/repositories/vitals_repository_impl.dart';
import 'package:lopitalo/features/vitals/domain/usecases/vitals_usecases.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:lopitalo/features/vitals/presentation/screens/vitals_history_screen.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/reading_detail_sheet.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/reading_edit_sheet.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/vital_entry.dart';
import '../../../../support/clinic_stack.dart';
import '../../../../support/session_fixture.dart';
import '../../../patients/patients_test_stack.dart';

void main() {
  late ClinicStack stack;
  late VitalsBloc bloc;
  setUp(() async {
    stack = await ClinicStack.create();
    await patientsSource(stack).admit(fakeAdmission());
    final source = VitalsLocalDataSource(
      manager: stack.t.manager,
      writer: stack.t.writer,
      reader: stack.reader,
      context: stack.clinical,
      current: stack.current,
    );
    await source.record({
      'diuresis': (23, null),
      'height': (182, null),
      'muac': (20, null),
      'head_circumference': (25, null),
    });
    final repository = VitalsRepositoryImpl(source);
    bloc = VitalsBloc(
      getVitalsData: GetVitalsData(repository, stack.current),
      record: RecordVitals(repository, stack.current),
    );
    bloc.add(const VitalsRequested());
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
    testWidgets('ouvre les mesures nommées et corrige le relevé sur $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        withSession(
          BlocProvider.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const VitalsHistoryScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('température · tension · pouls · SpO₂'), findsNothing);
      await tester.tap(find.text('23 mL/h'));
      await tester.pumpAndSettle();
      expect(find.byType(ReadingDetailSheet), findsOneWidget);
      for (final label in [
        'Diurèse',
        'Taille',
        'Périmètre brachial',
        'Périmètre crânien',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.ensureVisible(find.text('Modifier le relevé'));
      await tester.tap(find.text('Modifier le relevé'));
      await tester.pumpAndSettle();
      expect(find.byType(ReadingEditSheet), findsOneWidget);
      final field = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is VitalEntryField && w.field.code == 'diuresis',
        ),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(field).controller!.text, '23');
      await tester.ensureVisible(field);
      await tester.enterText(field, '42');
      expect(
        bloc.state.data!.history.single.values.map((v) => v.$1),
        contains('23 mL/h'),
      );
      await tester.ensureVisible(find.text('Valider la modification'));
      final saved = bloc.stream.firstWhere(
        (s) => s.submitStatus == LoadStatus.success,
      );
      await tester.tap(find.text('Valider la modification'));
      await tester.pump();
      await tester.runAsync(() => saved.timeout(const Duration(seconds: 15)));
      await tester.pumpAndSettle();
      expect(find.byType(ReadingEditSheet), findsNothing);
      expect(find.text('42 mL/h'), findsOneWidget);
      expect(bloc.state.data!.readingCount, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
