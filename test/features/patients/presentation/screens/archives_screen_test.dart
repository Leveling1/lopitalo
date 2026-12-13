import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/patients/presentation/screens/archives_screen.dart';
import 'package:lopitalo/features/patients/presentation/screens/patient_file_screen.dart';

import '../../../../support/clinic_stack.dart';
import '../../patients_test_stack.dart';
import '../../../../support/session_fixture.dart';

void main() {
  late ClinicStack stack;
  late PatientsBloc patients;
  late String admissionId;

  setUp(() async {
    stack = await ClinicStack.create();
    final source = patientsSource(stack);
    admissionId = await source.admit(fakeAdmission(lastName: 'Fictif Alpha'));
    await source.discharge(admissionId, 'Sorti');
    final other = await source.admit(fakeAdmission(lastName: 'Fictif Beta'));
    await source.discharge(other, 'Sorti');
    final repository = PatientsRepositoryImpl(source);
    patients = PatientsBloc(
      getPatientsData: GetPatientsData(repository, stack.current),
      openFile: OpenPatientFile(repository, stack.current),
      admit: AdmitPatient(repository, stack.current),
      markSeen: MarkPatientSeen(repository, stack.current),
      addClinicalFollowup: AddClinicalFollowup(repository, stack.current),
      updatePatient: UpdatePatient(repository, stack.current),
      discharge: DischargePatient(repository, stack.current),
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
    testWidgets('sorties simplifiées et ouverture de la fiche sur $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation:
            '${AppRoutes.archives}?scope=hospital&period=discharges',
        routes: [
          GoRoute(
            path: AppRoutes.archives,
            builder: (_, _) => const ArchivesScreen(),
          ),
          GoRoute(
            path: AppRoutes.patientFile,
            builder: (_, _) => const PatientFileScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        withSession(
          BlocProvider.value(
            value: patients,
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        await patients.stream.firstWhere((s) => s.status == LoadStatus.success);
      });
      await tester.pumpAndSettle();
      expect(find.text('Sorties d’aujourd’hui'), findsOneWidget);
      expect(find.text('Aujourd’hui'), findsNothing);
      expect(find.text('Filtres'), findsNothing);
      expect(find.text('Séjours terminés'), findsNothing);
      expect(find.text('Tout l’hôpital · 2 séjours'), findsOneWidget);
      await tester.tap(find.text('Fictif Alpha Paul'));
      await tester.runAsync(() async {
        await patients.stream.firstWhere(
          (s) => s.status == LoadStatus.success && s.selectedId == admissionId,
        );
      });
      await tester.pumpAndSettle();
      expect(find.byType(PatientFileScreen), findsOneWidget);
      expect(find.text('Fictif Alpha Paul'), findsOneWidget);
      expect(find.text('Fictif Beta Paul'), findsNothing);
      expect(find.byType(AlarmBanner), findsNothing);
      expect(find.text('Relevé'), findsNothing);
      expect(find.text('Nouveau relevé'), findsNothing);
      expect(tester.takeException(), isNull);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Sorties d’aujourd’hui'), findsOneWidget);
    });
  }
}
