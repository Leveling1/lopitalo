import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/patients/presentation/screens/patient_file_screen.dart';
import 'package:lopitalo/features/patients/presentation/widgets/clinical_followup_sheet.dart';
import 'package:lopitalo/features/patients/presentation/widgets/clinical_followup_view.dart';
import 'package:lopitalo/core/widgets/navigation/app_tabs.dart';
import 'package:lopitalo/core/widgets/forms/priority_option.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patient_edit_sheet.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patient_status_sheet.dart';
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
    testWidgets('modifie le patient et son statut sur $size', (tester) async {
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
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Vu'), findsNothing);
      expect(find.text('Marquer « vu »'), findsNothing);
      final tabs = tester.widget<AppTabs>(find.byType(AppTabs));
      expect(tabs.labels.take(4), [
        'Résumé',
        'Constantes',
        'Suivi clinique',
        'Examens',
      ]);
      await tester.tap(find.bySemanticsLabel('Plus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier le patient'));
      await tester.pumpAndSettle();
      expect(find.byType(PatientEditSheet), findsOneWidget);
      expect(find.text('Testeur'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Fictif');
      await tester.ensureVisible(find.text('Enregistrer'));
      var saved = bloc.stream.firstWhere(
        (s) =>
            s.action == PatientAction.edit &&
            s.actionStatus == LoadStatus.success,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      await tester.runAsync(() => saved.timeout(const Duration(seconds: 15)));
      await tester.pumpAndSettle();
      expect(find.byType(PatientEditSheet), findsNothing);
      expect(find.text('Fictif Paul'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Plus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier le statut'));
      await tester.pumpAndSettle();
      expect(find.byType(PatientStatusSheet), findsOneWidget);
      final originalPriority = bloc.state.data!.selected!.priorityId;
      final level = bloc.state.data!.selected!.priorityLevels.firstWhere(
        (l) => l.id != bloc.state.data!.selected!.priorityId,
      );
      final option = find.byWidgetPredicate(
        (w) => w is PriorityOption && w.label == level.label,
      );
      await tester.ensureVisible(option);
      await tester.tap(option);
      expect(bloc.state.data!.selected!.priorityId, originalPriority);
      await tester.ensureVisible(find.text('Annuler'));
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.selected!.priorityId, originalPriority);
      await tester.tap(find.bySemanticsLabel('Plus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier le statut'));
      await tester.pumpAndSettle();
      final selected = tester
          .widgetList<PriorityOption>(find.byType(PriorityOption))
          .singleWhere((option) => option.selected);
      expect(selected.label, bloc.state.data!.selected!.priority);
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.ensureVisible(find.text('Valider la modification'));
      saved = bloc.stream.firstWhere(
        (s) =>
            s.action == PatientAction.clinical &&
            s.actionStatus == LoadStatus.success,
      );
      await tester.tap(find.text('Valider la modification'));
      await tester.pump();
      await tester.runAsync(() => saved.timeout(const Duration(seconds: 15)));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.selected!.priority, level.label);
      expect(find.byType(PatientStatusSheet), findsNothing);
      await tester.ensureVisible(find.text('Suivi clinique').first);
      await tester.tap(find.text('Suivi clinique').first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Ouvrir la fiche'));
      await tester.pumpAndSettle();
      expect(find.text('Statut du patient'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
    testWidgets('ajout et résumé partiel du suivi clinique sur $size', (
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
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(ClinicalSection.subjective.label), findsNothing);
      await tester.ensureVisible(find.text('Suivi clinique').first);
      await tester.tap(find.text('Suivi clinique').first);
      await tester.pumpAndSettle();
      expect(find.text('Aucun suivi clinique'), findsOneWidget);
      await tester.tap(find.text('Ajouter un suivi clinique'));
      await tester.pumpAndSettle();
      expect(find.byType(ClinicalFollowupSheet), findsOneWidget);
      expect(find.byType(AppInput), findsNWidgets(4));
      expect(find.byType(PriorityOption), findsNothing);
      expect(find.text('Statut du patient'), findsNothing);
      await tester.enterText(
        find.byType(TextField).first,
        'Observation fictive',
      );
      await tester.ensureVisible(find.text('Enregistrer'));
      final saved = bloc.stream.firstWhere(
        (s) => s.actionStatus == LoadStatus.success,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      await tester.runAsync(() async {
        await saved.timeout(const Duration(seconds: 15));
      });
      await tester.pumpAndSettle();
      expect(find.byType(ClinicalFollowupSheet), findsNothing);
      expect(find.text('Observation fictive'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Ouvrir la fiche'));
      await tester.pumpAndSettle();
      expect(find.text('Observation fictive'), findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel('Modifier ${ClinicalSection.subjective.label}'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppInput), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Observation fictive',
      );
      await tester.enterText(
        find.byType(TextField),
        'Observation corrigée fictive',
      );
      await tester.ensureVisible(find.text('Enregistrer'));
      final corrected = bloc.stream.firstWhere(
        (s) => s.actionStatus == LoadStatus.success,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pump();
      await tester.runAsync(
        () => corrected.timeout(const Duration(seconds: 15)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Observation corrigée fictive'), findsOneWidget);
      expect(find.text('Observation fictive'), findsNothing);
      await tester.ensureVisible(find.text('Résumé'));
      await tester.tap(find.text('Résumé'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(ClinicalFollowupSummary));
      await tester.pumpAndSettle();
      expect(find.text('Observation corrigée fictive'), findsOneWidget);
      expect(find.text('Observation fictive'), findsNothing);
      expect(find.text(ClinicalSection.subjective.label), findsOneWidget);
      expect(find.text(ClinicalSection.diagnosis.label), findsNothing);
      expect(find.text(ClinicalSection.treatment.label), findsNothing);
      expect(find.text(ClinicalSection.monitoring.label), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
