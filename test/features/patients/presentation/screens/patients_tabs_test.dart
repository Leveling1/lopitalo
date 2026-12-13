import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/patients/presentation/screens/patients_screen.dart';
import '../../../../support/clinic_stack.dart';
import '../../../handover/handover_test_stack.dart';
import '../../patients_test_stack.dart';

class _Gate implements SessionGate {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late ClinicStack stack;
  late PatientsBloc patients;
  late String alpha;
  setUp(() async {
    stack = await ClinicStack.create();
    final source = patientsSource(stack);
    alpha = await source.admit(fakeAdmission(lastName: 'Alpha fictif'));
    await handoverSource(stack).addNote('Note fictive visible');
    await source.admit(fakeAdmission(lastName: 'Zulu fictif', level: 0));
    final repository = PatientsRepositoryImpl(source);
    patients = PatientsBloc(
      getPatientsData: GetPatientsData(repository, stack.current),
      openFile: OpenPatientFile(repository, stack.current),
      admit: AdmitPatient(repository, stack.current),
      markSeen: MarkPatientSeen(repository, stack.current),
      discharge: DischargePatient(repository, stack.current),
      addClinicalFollowup: AddClinicalFollowup(repository, stack.current),
      updatePatient: UpdatePatient(repository, stack.current),
    );
  });
  tearDown(() async {
    await patients.close();
    await stack.dispose();
  });
  for (final size in [
    const Size(402, 874),
    const Size(834, 1194),
    const Size(1440, 1000),
  ]) {
    testWidgets('suivi et transmissions sur $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final session = SessionCubit(_Gate());
      addTearDown(session.close);
      final router = GoRouter(
        initialLocation: AppRoutes.patients,
        routes: [
          GoRoute(
            path: AppRoutes.patients,
            builder: (_, _) => const PatientsScreen(),
          ),
          GoRoute(
            path: AppRoutes.handoverThread,
            builder: (_, _) =>
                const Scaffold(body: Text('Transmission ouverte')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: patients),
            BlocProvider.value(value: session),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.runAsync(() async {
        if (patients.state.status != LoadStatus.success) {
          await patients.stream.firstWhere(
            (s) => s.status == LoadStatus.success,
          );
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('Suivi'), findsOneWidget);
      expect(find.text('Transmissions'), findsOneWidget);
      await tester.tap(find.text('Transmissions'));
      await tester.pumpAndSettle();
      expect(find.text('Note fictive visible'), findsOneWidget);
      expect(find.text('Zulu fictif Paul'), findsNothing);
      expect(find.text('Tous les services'), findsOneWidget);
      await tester.tap(find.text('Alpha fictif Paul'));
      await tester.runAsync(() async {
        if (patients.state.selectedId == alpha &&
            patients.state.status == LoadStatus.success) {
          return;
        }
        await patients.stream
            .firstWhere(
              (s) => s.status == LoadStatus.success && s.selectedId == alpha,
            )
            .timeout(const Duration(seconds: 10));
      });
      await tester.pumpAndSettle();
      expect(find.text('Transmission ouverte'), findsOneWidget);
      expect(stack.clinical.admissionId, alpha);
      expect(tester.takeException(), isNull);
    });
  }
}
