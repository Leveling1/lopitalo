import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import '../../settings_test_stack.dart';

Future<void> send(
  SettingsBloc bloc,
  SettingsEvent event,
  bool Function(SettingsState) done,
) async {
  final completed = bloc.stream
      .firstWhere(done)
      .timeout(const Duration(seconds: 5));
  bloc.add(event);
  await completed;
}

void main() {
  late SettingsTestStack s;
  late SettingsBloc bloc;
  setUp(() async {
    s = await SettingsTestStack.create();
    bloc = s.bloc();
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });
  Future<void> load() => send(
    bloc,
    const SettingsRequested(),
    (state) => state.status == LoadStatus.success,
  );
  test(
    'charge les données réelles et suit les changements cliniques',
    () async {
      expect(bloc.state.status, LoadStatus.initial);
      await load();
      final changed = bloc.stream.firstWhere(
        (state) => state.data?.dayShiftHour == 9,
      );
      await s.source.saveShiftHours(9, 21);
      await changed.timeout(const Duration(seconds: 5));
      expect(bloc.state.data!.nightShiftHour, 21);
    },
  );
  test(
    'édite et sauvegarde une priorité depuis les événements de formulaire',
    () async {
      await load();
      final id = bloc.state.data!.levels.first.id;
      await send(
        bloc,
        SettingsPriorityFieldChanged(
          id,
          name: 'Nouveau nom',
          tone: 'watch',
          delay: '90',
        ),
        (state) => state.priorityDrafts[id]?.delayMinutes == 90,
      );
      await send(
        bloc,
        const SettingsPrioritiesSaved(),
        (state) =>
            state.actionStatus == LoadStatus.success &&
            state.data!.levels.first.label == 'Nouveau nom',
      );
      expect((await s.source.readSettingsData()).levels.first.delayMinutes, 90);
    },
  );
  test(
    'une saisie invalide conserve le brouillon et expose une Failure',
    () async {
      await load();
      final id = bloc.state.data!.levels.first.id;
      await send(
        bloc,
        SettingsPriorityFieldChanged(id, delay: 'abc'),
        (state) => state.priorityDrafts[id]?.delayMinutes == -1,
      );
      await send(
        bloc,
        const SettingsPrioritiesSaved(),
        (state) => state.actionStatus == LoadStatus.failure,
      );
      expect(bloc.state.failure, isA<ValidationFailure>());
      expect(bloc.state.priorityDrafts, contains(id));
    },
  );
  test('ajoute un rôle et modifie sa permission', () async {
    await load();
    await send(
      bloc,
      const SettingsRoleEdited(
        SettingsRole(id: '', name: 'Rôle fictif', permissions: {}),
      ),
      (state) => state.roleDraft != null,
    );
    await send(
      bloc,
      const SettingsRolePermissionChanged('patient.read', true),
      (state) => state.roleDraft!.permissions.contains('patient.read'),
    );
    await send(
      bloc,
      const SettingsRoleSaved(),
      (state) => state.data!.roles.contains('Rôle fictif'),
    );
    expect(
      (await s.source.readSettingsData()).roleItems
          .firstWhere((r) => r.name == 'Rôle fictif')
          .permissions,
      {'patient.read'},
    );
  });
  test('enregistre la taille et les deux heures de garde', () async {
    await load();
    await send(
      bloc,
      const SettingsTextSizeChanged(2),
      (state) => state.data?.textSize == 2,
    );
    await send(
      bloc,
      const SettingsShiftHourChanged('7', day: true),
      (state) => state.dayHour == 7,
    );
    await send(
      bloc,
      const SettingsShiftHourChanged('19', day: false),
      (state) => state.nightHour == 19,
    );
    await send(
      bloc,
      const SettingsShiftsSaved(),
      (state) =>
          state.data?.dayShiftHour == 7 && state.data?.nightShiftHour == 19,
    );
  });
  test('la déconnexion oublie les données et les brouillons', () async {
    await load();
    s.clinic.current.clear();
    final cleared = bloc.stream.firstWhere(
      (state) => state.status == LoadStatus.failure && state.data == null,
    );
    s.clinic.clinical.clear();
    await cleared.timeout(const Duration(seconds: 5));
    expect(bloc.state.failure, isA<PermissionFailure>());
    expect(bloc.state.priorityDrafts, isEmpty);
  });
  test('libère son abonnement aux changements', () async {
    await bloc.close();
    s.clinic.clinical.notify(ClinicalChange.data);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.isClosed, isTrue);
  });
}
