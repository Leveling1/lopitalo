import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/wizard_footer.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';
import 'package:lopitalo/features/establishment/presentation/screens/register_screen.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/wizard_steps.dart';

class _RegistrationRepository implements EstablishmentRepository {
  _RegistrationRepository({this.complete = false});
  final bool complete;
  @override
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft() async =>
      Right(
        complete
            ? EstablishmentFixtures.data.copyWith(
                name: 'Établissement fictif',
                services: ['Service fictif'],
                organisation: const [
                  ServiceDraft(
                    name: 'Service fictif',
                    shortName: 'Service fictif',
                    roomCount: 1,
                  ),
                ],
                rooms: const [
                  RoomDraft(
                    name: 'Salle fictive',
                    prefix: 'F',
                    beds: ['F1'],
                    service: 'Service fictif',
                  ),
                ],
              )
            : EstablishmentFixtures.data,
      );
}

void main() {
  setUpAll(() async {
    for (final family in [
      'AtkinsonHyperlegibleNext',
      'AtkinsonHyperlegibleMono',
    ]) {
      final loader = FontLoader(
        family == 'AtkinsonHyperlegibleNext'
            ? 'Atkinson Hyperlegible Next'
            : 'Atkinson Hyperlegible Mono',
      )..addFont(rootBundle.load('assets/fonts/$family-Variable.ttf'));
      await loader.load();
    }
  });
  for (final (size, scale) in [
    (const Size(320, 640), 1.0),
    (const Size(360, 780), 1.0),
    (const Size(800, 1280), 1.0),
    (const Size(1280, 800), 1.0),
    (const Size(1440, 900), 1.0),
    (const Size(360, 780), 1.5),
  ]) {
    testWidgets('les six étapes restent visibles à $size, texte ×$scale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final bloc = EstablishmentBloc(
        GetRegistrationDraft(_RegistrationRepository(complete: true)),
      )..add(const EstablishmentRequested());
      addTearDown(bloc.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var step = 0; step < WizardCopy.count; step++) {
        expect(tester.takeException(), isNull, reason: 'étape $step');
        final body = find.byType(StepBody);
        expect(body, findsOneWidget);
        // Le pied ne doit pas prendre la place du formulaire.
        // Un état vide peut être court ; il doit rester affiché sans overflow.
        expect(tester.getSize(body).height, greaterThan(0));
        final footer = find.byType(WizardFooter);
        expect(tester.getSize(footer).height, lessThan(size.height / 3));
        expect(
          tester.getTopLeft(body).dy,
          lessThan(tester.getTopLeft(footer).dy - 100),
        );
        if (step < WizardCopy.count - 1) {
          await tester.tap(find.text('Suivant'));
          await tester.pumpAndSettle();
        }
      }

      for (var step = WizardCopy.count - 2; step >= 0; step--) {
        await tester.tap(find.text('Retour'));
        await tester.pumpAndSettle();
        expect(tester.widget<StepBody>(find.byType(StepBody)).step, step);
        expect(tester.takeException(), isNull, reason: 'étape $step');
      }
    });
  }
  testWidgets(
    'ajoute un service, une salle et un rôle depuis les pages vides',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final bloc = EstablishmentBloc(
        GetRegistrationDraft(_RegistrationRepository()),
      )..add(const EstablishmentRequested());
      addTearDown(bloc.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(bloc.state.data!.services, isEmpty);
      await tester.enterText(
        find.byType(TextField).first,
        'Établissement fictif',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Service fictif');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.services, ['Service fictif']);
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter une salle'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Salle fictive');
      await tester.enterText(find.byType(TextField).at(1), 'F');
      await tester.enterText(find.byType(TextField).at(2), '2');
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.rooms.single.beds, ['F1', 'F2']);
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter un rôle'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Rôle fictif');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.roles.single.name, 'Rôle fictif');
      Future<void> action(String label) async {
        final target = find.byWidgetPredicate(
          (w) => w is AppIconButton && w.label == label,
        );
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> confirmDelete(String label) async {
        await action(label);
        await tester.tap(find.text('Supprimer'));
        await tester.pumpAndSettle();
      }

      await confirmDelete('Supprimer Rôle fictif');
      expect(bloc.state.data!.roles, isEmpty);
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter un niveau'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Niveau fictif');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.levels.single.label, 'Niveau fictif');
      await confirmDelete('Supprimer Niveau fictif');
      expect(bloc.state.data!.levels, isEmpty);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Retour'));
        await tester.pumpAndSettle();
      }
      await action('Modifier F1');
      await tester.enterText(find.byType(TextField), 'Lit renommé');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.rooms.single.beds.first, 'Lit renommé');
      await confirmDelete('Supprimer F2');
      expect(bloc.state.data!.rooms.single.beds, ['Lit renommé']);
      await action('Modifier Salle fictive');
      expect(find.text('Lits créés'), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'Salle renommée');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.rooms.single.name, 'Salle renommée');
      expect(bloc.state.data!.rooms.single.beds, ['Lit renommé']);
      await confirmDelete('Supprimer Salle renommée');
      expect(bloc.state.data!.rooms, isEmpty);
      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();
      await confirmDelete('Supprimer Service fictif');
      expect(bloc.state.data!.services, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  for (final size in [const Size(360, 780), const Size(1440, 900)]) {
    testWidgets('bloque les étapes et lie pays et ville à $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final bloc = EstablishmentBloc(
        GetRegistrationDraft(_RegistrationRepository()),
      )..add(const EstablishmentRequested());
      addTearDown(bloc.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fuseau horaire'), findsNothing);
      expect(bloc.state.data!.city, 'Kinshasa');
      expect(find.text('RDC'), findsOneWidget);
      expect(find.text('République démocratique du Congo'), findsNothing);
      if (size.width > 1000) {
        await tester.tap(find.text('Votre compte'));
        await tester.pumpAndSettle();
        expect(bloc.state.step, 0);
      }
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      expect(bloc.state.step, 0);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        tester.widget<AppInput>(find.byType(AppInput).first).look,
        AppInputLook.error,
      );
      expect(find.text('Saisissez le nom de l’établissement.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).first,
        'Établissement fictif',
      );
      await tester.pumpAndSettle();
      final country = find.byType(AppDropdown).first;
      await tester.ensureVisible(country);
      await tester.tap(country);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'rwanda');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rwanda'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.city, isEmpty);
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      expect(bloc.state.step, 0);
      final city = find.byType(AppDropdown).last;
      await tester.ensureVisible(city);
      await tester.tap(city);
      await tester.pumpAndSettle();
      expect(find.text('Kinshasa'), findsNothing);
      await tester.enterText(find.byType(TextField).last, 'kigali');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.text('Kigali')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kigali'));
      await tester.pumpAndSettle();
      expect(bloc.state.data!.timezone, 'Africa/Kigali');
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      expect(bloc.state.step, 1);
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      expect(bloc.state.step, 1);
      await tester.enterText(find.byType(TextField), 'Service fictif');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      expect(bloc.state.step, 2);
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
      expect(bloc.state.step, 2);
      expect(tester.takeException(), isNull);
    });
  }
}
