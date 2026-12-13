import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/features/lab/data/repositories/lab_repository_impl.dart';
import 'package:lopitalo/features/lab/domain/usecases/lab_usecases.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/features/lab/presentation/screens/lab_request_screen.dart';
import '../../../../support/clinic_stack.dart';
import '../../../patients/patients_test_stack.dart';
import '../../lab_test_stack.dart';

void main() {
  late ClinicStack stack;
  late LabBloc bloc;
  setUp(() async {
    stack = await ClinicStack.create();
    await patientsSource(stack).admit(fakeAdmission());
    final repository = LabRepositoryImpl(labSource(stack));
    bloc = LabBloc(
      getLabData: GetLabData(repository, stack.current),
      requestExams: RequestExams(repository, stack.current),
      receiveSample: ReceiveSample(repository, stack.current),
      recordResult: RecordLabResult(repository, stack.current),
    );
    bloc.add(const LabRequested());
    await bloc.stream.firstWhere((s) => s.status == LoadStatus.success);
  });
  tearDown(() async {
    await bloc.close();
    await stack.dispose();
  });

  for (final size in [
    const Size(390, 844),
    const Size(800, 1100),
    const Size(1440, 900),
  ]) {
    testWidgets('saisie successive sans catalogue à ${size.width} dp', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const LabRequestScreen()),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chercher un examen'), findsNothing);
      expect(find.byType(AppInput), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Examen fictif A');
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(bloc.state.examCount, 1);
      expect(bloc.state.examNames, ['Examen fictif A', '']);
      expect(find.byType(AppInput), findsNWidgets(2));
      await tester.enterText(find.byType(TextField).at(1), 'Examen fictif B');
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppInput), findsNWidgets(3));
      expect(find.text('Examen fictif A'), findsOneWidget);
      expect(find.text('Envoyer 2 demandes'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
