import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/features/ward/domain/usecases/manage_ward_rooms.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/patients/presentation/screens/admission_screen.dart';
import 'package:lopitalo/features/ward/data/repositories/ward_repository_impl.dart';
import 'package:lopitalo/features/ward/domain/usecases/ward_usecases.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/features/ward/presentation/screens/change_bed_screen.dart';

import '../../../../support/clinic_stack.dart';
import '../../../ward/ward_test_stack.dart';
import '../../patients_test_stack.dart';

void main() {
  late ClinicStack stack;
  late PatientsBloc patients;
  late WardBloc ward;

  setUpAll(() async {
    final loader = FontLoader('Atkinson Hyperlegible Next')
      ..addFont(
        rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
      );
    await loader.load();
  });
  setUp(() async {
    stack = await ClinicStack.create();
    final repository = PatientsRepositoryImpl(patientsSource(stack));
    final beds = WardRepositoryImpl(wardSource(stack));
    patients = PatientsBloc(
      getPatientsData: GetPatientsData(repository, stack.current),
      selectAdmissionService: SelectWardService(beds, stack.current),
      openFile: OpenPatientFile(repository, stack.current),
      admit: AdmitPatient(repository, stack.current),
      markSeen: MarkPatientSeen(repository, stack.current),
      addClinicalFollowup: AddClinicalFollowup(repository, stack.current),
      updatePatient: UpdatePatient(repository, stack.current),
      discharge: DischargePatient(repository, stack.current),
    );
    ward = WardBloc(
      getWardPlan: GetWardPlan(beds, stack.current),
      selectBed: SelectWardBed(beds, stack.current),
      selectService: SelectWardService(beds, stack.current),
      markSeen: MarkBedSeen(beds, stack.current),
      changeBed: ChangeBed(beds, stack.current),
      setAvailable: SetBedAvailable(beds, stack.current),
      addRoom: AddWardRoom(beds, stack.current),
      updateRoom: UpdateWardRoom(beds, stack.current),
      deleteRoom: DeleteWardRoom(beds, stack.current),
    );
    patients.add(const PatientsRequested());
    ward.add(const WardRequested());
    await Future.wait([
      patients.stream.firstWhere((s) => s.status == LoadStatus.success),
      ward.stream.firstWhere((s) => s.status == LoadStatus.success),
    ]);
  });
  tearDown(() async {
    await patients.close();
    await ward.close();
    await stack.dispose();
  });

  Future<void> show(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: AppRoutes.admission,
      routes: [
        GoRoute(
          path: AppRoutes.admission,
          builder: (_, _) => const AdmissionScreen(),
        ),
        GoRoute(
          path: AppRoutes.changeBed,
          builder: (_, _) => const ChangeBedScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: patients),
          BlocProvider.value(value: ward),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, int index, String value) async {
    final input = find.descendant(
      of: find.byType(AppInput).at(index),
      matching: find.byType(TextField),
    );
    await tester.ensureVisible(input);
    await tester.enterText(input, value);
  }

  for (final size in [
    const Size(402, 874),
    const Size(834, 1194),
    const Size(1440, 1000),
  ]) {
    testWidgets('informations pédiatriques et date de naissance sur $size', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final units = await stack.reader.careUnits();
        stack.clinical.unitId = units
            .firstWhere((u) => u.name == 'Pédiatrie')
            .id;
        patients.add(const PatientsRequested());
        await patients.stream.firstWhere(
          (state) =>
              state.status == LoadStatus.success &&
              state.data!.admission.pediatric,
        );
      });
      await show(tester, size);
      expect(find.text('Non renseigné'), findsOneWidget);
      expect(find.text('Date de naissance'), findsOneWidget);
      expect(find.text('Parent / accompagnant'), findsOneWidget);
      expect(find.text('Téléphone de l’accompagnant'), findsOneWidget);
      expect(find.text('Terme de naissance'), findsOneWidget);
      expect(find.text('Poids de naissance'), findsOneWidget);
      expect(find.text('Statut vaccinal'), findsOneWidget);
      await enter(tester, 0, 'Enfant fictif');
      await enter(tester, 1, 'Test');
      await tap(tester, 'Choisir une date');
      expect(find.byType(DatePickerDialog), findsOneWidget);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate.year, 1900);
      await tap(tester, 'Choisir');
      await tap(tester, 'Suivant');
      expect(find.text('Étape 2 sur 3 · Motif'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets('validation et contenu des trois étapes sur $size', (
      tester,
    ) async {
      await show(tester, size);
      await tap(tester, 'Suivant');
      expect(find.text('Étape 1 sur 3 · Identité'), findsOneWidget);
      expect(find.text('Indiquez le nom et le prénom.'), findsOneWidget);
      await enter(tester, 0, 'Fictif');
      await enter(tester, 1, 'Test');
      await enter(tester, 2, '34');
      await tap(tester, 'Suivant');
      expect(find.text('Indiquez le sexe.'), findsOneWidget);
      await tap(tester, 'Femme');
      await tap(tester, 'Suivant');
      expect(find.text('Étape 2 sur 3 · Motif'), findsOneWidget);
      expect(find.byType(AppInput), findsNWidgets(2));
      expect(tester.getSize(find.byType(ListView)).height, greaterThan(200));
      await tap(tester, 'Suivant');
      expect(find.text("Indiquez le motif d'hospitalisation."), findsOneWidget);
      await enter(tester, 0, 'Motif fictif');
      await tap(tester, 'Suivant');
      expect(find.text('Étape 3 sur 3 · Prise en charge'), findsOneWidget);
      expect(find.text('Priorité'), findsOneWidget);
      expect(find.text('Dans 3 j'), findsNothing);
      await tap(tester, 'Choisir une date');
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tap(tester, 'Annuler');
      expect(find.text('Effacer la date'), findsNothing);
      await tap(tester, 'Choisir une date');
      await tap(tester, 'Choisir');
      expect(find.text('Effacer la date'), findsOneWidget);
      await tap(tester, 'Retour');
      await tap(tester, 'Suivant');
      expect(find.text('Effacer la date'), findsOneWidget);
      await tap(tester, 'Effacer la date');
      expect(find.text('Choisir une date'), findsOneWidget);
      await tap(tester, 'Retour');
      expect(find.text('Motif fictif'), findsOneWidget);
      await tap(tester, 'Retour');
      expect(find.text('Fictif'), findsOneWidget);
      expect(find.text('Test'), findsOneWidget);
      expect(find.text('34'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('le lit touché remplace le lit du formulaire déjà chargé', (
    tester,
  ) async {
    final oldBed = patients.state.data!.admission.bedId;
    final chosen = ward.state.data!.transferBeds.last;
    expect(chosen.bedId, isNot(oldBed));
    await wardSource(stack).selectBed(chosen);
    await show(tester, const Size(402, 874));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Lit ${chosen.bed}', findRichText: true),
      findsOneWidget,
    );
    await tap(tester, 'Changer');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choisir le lit ${chosen.bed}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('service choisi : seuls ses lits libres sont proposés', (
    tester,
  ) async {
    final unitId = await stack.t.writer.insert('units', {
      'name': 'Service fictif secondaire',
      'kind': 'care',
      'sort_order': 99,
    });
    final roomId = await stack.t.writer.insert('rooms', {
      'unit_id': unitId,
      'name': 'Salle fictive secondaire',
    });
    for (final label in ['X10', 'X2']) {
      await stack.t.writer.insert('beds', {
        'room_id': roomId,
        'label': label,
        'status': 'in_service',
      });
    }
    await show(tester, const Size(402, 874));
    await tester.runAsync(() async {
      patients.add(const PatientsRequested());
      await patients.stream.firstWhere(
        (s) => s.data!.services.any((u) => u.$1 == unitId),
      );
    });
    await tester.pumpAndSettle();
    await enter(tester, 0, 'Fictif');
    await tester.tap(find.byType(AppDropdown));
    await tester.pumpAndSettle();
    final selected = patients.stream.firstWhere(
      (s) =>
          s.action == PatientAction.service &&
          s.actionStatus == LoadStatus.success,
    );
    await tester.tap(find.text('Service fictif secondaire'));
    await tester.pump();
    await tester.runAsync(() => selected);
    await tester.pumpAndSettle();
    expect(patients.state.data!.admission.serviceId, unitId);
    expect(find.text('Fictif'), findsOneWidget);
    await tap(tester, 'Changer');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('X2'), findsOneWidget);
    expect(find.text('X10'), findsOneWidget);
    expect(find.text('A1'), findsNothing);
    expect(
      tester.getTopLeft(find.text('X2')).dx,
      lessThan(tester.getTopLeft(find.text('X10')).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('changer de salle avant admission conserve les champs', (
    tester,
  ) async {
    final unit = await stack.reader.activeUnit();
    final room = await stack.t.writer.insert('rooms', {
      'unit_id': unit!.id,
      'name': 'Salle fictive B',
    });
    await stack.t.writer.insert('beds', {
      'room_id': room,
      'label': 'B99',
      'status': 'in_service',
    });
    ward.add(const WardRequested());
    await tester.runAsync(
      () => ward.stream.firstWhere(
        (s) => s.data!.transferBeds.any((b) => b.bed == 'B99'),
      ),
    );
    await show(tester, const Size(402, 874));
    await enter(tester, 0, 'Fictif');
    await tap(tester, 'Changer');
    expect(find.text('Motif'), findsNothing);
    await tap(tester, 'B99');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(ward.state.selectedTransferBed?.bed, 'B99');
    expect(find.text('Choisir le lit B99'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Choisir le lit B99'));
      await ward.stream.firstWhere((s) => s.actionStatus == LoadStatus.success);
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Lit B99', findRichText: true), findsOneWidget);
    expect(find.text('Fictif'), findsOneWidget);
    expect(stack.clinical.admissionId, isNull);
    expect(tester.takeException(), isNull);
  });
}
