import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/patients/presentation/screens/patient_file_screen.dart';
import 'package:lopitalo/core/widgets/navigation/app_tabs.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/features/audit/presentation/screens/audit_record_screen.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';
import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart'
    show AuditData;
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';
import 'package:lopitalo/features/audit/domain/usecases/get_audit_data.dart';
import '../../../handover/handover_test_stack.dart';
import 'package:lopitalo/features/handover/data/repositories/handover_repository_impl.dart';
import 'package:lopitalo/features/handover/domain/usecases/handover_usecases.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:lopitalo/features/handover/presentation/screens/handover_thread_screen.dart';
import 'package:lopitalo/features/handover/presentation/widgets/new_handover_sheet.dart';
import '../../../../support/clinic_stack.dart';
import '../../patients_test_stack.dart';
import '../../../../support/session_fixture.dart';

void main() {
  late ClinicStack stack;
  late PatientsBloc bloc;
  setUp(() async {
    stack = await ClinicStack.create();
    final source = patientsSource(stack);
    await source.admit(fakeAdmission());
    final repository = PatientsRepositoryImpl(source);
    bloc = PatientsBloc(
      getPatientsData: GetPatientsData(repository, stack.current),
      openFile: OpenPatientFile(repository, stack.current),
      admit: AdmitPatient(repository, stack.current),
      markSeen: MarkPatientSeen(repository, stack.current),
      discharge: DischargePatient(repository, stack.current),
      addClinicalFollowup: AddClinicalFollowup(repository, stack.current),
      updatePatient: UpdatePatient(repository, stack.current),
    );
    bloc.add(const PatientsRequested());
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
    for (final editable in [true, false]) {
      testWidgets('actions des onglets sur $size, ajout : $editable', (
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
                home: const PatientFileScreen(),
              ),
            ),
            permissions: editable ? TestRights.nurse : TestRights.direction,
          ),
        );
        await tester.pumpAndSettle();
        final tabs = tester.widget<AppTabs>(find.byType(AppTabs));
        expect(tabs.labels, [
          'Résumé',
          'Constantes',
          'Suivi clinique',
          'Examens',
          'Notes',
          if (!editable) 'Historique',
        ]);
        for (final (tab, label) in [
          (0, 'Nouveau relevé'),
          (1, 'Nouveau relevé'),
          (2, 'Ajouter un suivi clinique'),
          (3, 'Demander un examen'),
          (4, 'Créer une note'),
        ]) {
          tabs.onChanged(tab);
          await tester.pumpAndSettle();
          final expected = editable && tab != 3;
          expect(
            find.widgetWithText(AppButton, label),
            expected ? findsOneWidget : findsNothing,
          );
          for (final other in [
            'Nouveau relevé',
            'Ajouter un suivi clinique',
            'Demander un examen',
            'Créer une note',
          ]) {
            if (other != label) {
              expect(find.widgetWithText(AppButton, other), findsNothing);
            }
          }
        }
        if (!editable) {
          tabs.onChanged(5);
          await tester.pumpAndSettle();
          expect(find.text("Ouvrir l'historique du dossier"), findsOneWidget);
          expect(find.text('Nouveau relevé'), findsNothing);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets(
    'actions ouvrent le formulaire correspondant et sélection historique',
    (tester) async {
      final r = HandoverRepositoryImpl(handoverSource(stack));
      final handover = HandoverBloc(
        getHandoverData: GetHandoverData(r, stack.current),
        addHandover: AddHandover(r, stack.current),
        setTaskDone: SetTaskDone(r, stack.current),
        openTask: OpenTaskPatient(r, stack.current),
      );
      final auditRepository = _AuditRepository();
      final audit = AuditBloc(
        getAuditLog: GetAuditLog(auditRepository, stack.current),
        getRecordAccesses: GetRecordAccesses(auditRepository, stack.current),
      );
      addTearDown(handover.close);
      addTearDown(audit.close);
      handover.add(const HandoverRequested());
      audit.add(const AuditRequested());
      await handover.stream.firstWhere((s) => s.status == LoadStatus.success);
      if (audit.state.status != LoadStatus.success) {
        await audit.stream.firstWhere((s) => s.status == LoadStatus.success);
      }
      final router = GoRouter(
        initialLocation: AppRoutes.patientFile,
        routes: [
          GoRoute(
            path: AppRoutes.patientFile,
            builder: (_, _) => const PatientFileScreen(),
          ),
          GoRoute(
            path: AppRoutes.handoverThread,
            builder: (_, _) => const HandoverThreadScreen(),
          ),
          GoRoute(
            path: AppRoutes.labRequest,
            builder: (_, _) => const Scaffold(body: Text('Formulaire examen')),
          ),
          GoRoute(
            path: AppRoutes.auditRecord,
            builder: (_, _) => const AuditRecordScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        withSession(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: bloc),
              BlocProvider.value(value: handover),
              BlocProvider.value(value: audit),
            ],
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      tester.widget<AppTabs>(find.byType(AppTabs)).onChanged(3);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Demander un examen'));
      await tester.pumpAndSettle();
      expect(find.text('Formulaire examen'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      tester.widget<AppTabs>(find.byType(AppTabs)).onChanged(4);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer une note'));
      await tester.pumpAndSettle();
      expect(find.byType(NewHandoverSheet), findsOneWidget);
      expect(find.text('À faire à'), findsNothing);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.byType(NewHandoverSheet), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      tester.widget<AppTabs>(find.byType(AppTabs)).onChanged(5);
      await tester.pumpAndSettle();
      await tester.tap(find.text("Ouvrir l'historique du dossier"));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppChip>(find.widgetWithText(AppChip, 'Modifications'))
            .selected,
        isTrue,
      );
      final loaded = audit.stream.firstWhere(
        (s) => s.accesses && s.status == LoadStatus.success,
      );
      await tester.tap(find.text('Consultations du dossier'));
      await tester.pump();
      await tester.runAsync(() => loaded.timeout(const Duration(seconds: 15)));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppChip>(find.widgetWithText(AppChip, 'Modifications'))
            .selected,
        isFalse,
      );
      expect(
        tester
            .widget<AppChip>(
              find.widgetWithText(AppChip, 'Consultations du dossier'),
            )
            .selected,
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

// Même contenu dans les deux modes : le repère suit bien l'état du bloc.
class _AuditRepository implements AuditRepository {
  static const data = AuditData(
    service: 'Service fictif',
    day: 'Toutes les dates',
    events: [],
    patient: 'Patient fictif',
    recordIntro: 'Historique fictif',
    recordEvents: [],
    table: [],
    selectedTitle: '',
    selectedTime: '',
    selectedChange: ('', ''),
    selectedFacts: [],
    selectedNote: '',
    periods: [],
    types: [],
    resultCount: 0,
    desktopFilters: [],
    canReadAccesses: true,
  );
  @override
  Future<Either<Failure, AuditData>> getAuditData([
    AuditFilter filter = const AuditFilter(),
  ]) async => const Right(data);
  @override
  Future<Either<Failure, AuditData>> getRecordAccesses(
    AuditFilter filter,
  ) async => const Right(data);
}
