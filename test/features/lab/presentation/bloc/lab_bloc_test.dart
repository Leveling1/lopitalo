import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/lab/data/repositories/lab_repository_impl.dart';
import 'package:lopitalo/features/lab/domain/usecases/lab_usecases.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';

import '../../../../support/clinic_stack.dart';
import '../../../patients/patients_test_stack.dart';
import '../../lab_test_stack.dart';

void main() {
  late ClinicStack s;
  late LabBloc bloc;

  setUp(() async {
    s = await ClinicStack.create();
    await patientsSource(s).admit(fakeAdmission());
    final r = LabRepositoryImpl(labSource(s));
    bloc = LabBloc(
      getLabData: GetLabData(r, s.current),
      requestExams: RequestExams(r, s.current),
      receiveSample: ReceiveSample(r, s.current),
      recordResult: RecordLabResult(r, s.current),
      watch: WatchClinicalChanges(s.clinical),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<LabState> next(bool Function(LabState) test) =>
      bloc.stream.firstWhere(test);

  test(
    'saisie libre : champs successifs, envoi et réponse sans paramètres',
    () async {
      bloc.add(const LabRequested());
      await next((s) => s.status == LoadStatus.success);
      bloc.add(const LabCatalogOpened());
      bloc.add(const LabExamNameChanged(0, '  Examen fictif A  '));
      final first = await next((s) => s.examNames.length == 2);
      expect(first.examNames.last, isEmpty);
      expect(first.examCount, 1);
      bloc.add(const LabExamNameChanged(0, 'Examen fictif corrigé'));
      await next((s) => s.examNames.first == 'Examen fictif corrigé');
      expect(bloc.state.examNames.length, 2);
      bloc.add(const LabExamNameChanged(1, 'Examen fictif B'));
      final second = await next((s) => s.examNames.length == 3);
      expect(second.examCount, 2);
      bloc.add(const LabExamNameChanged(0, '  '));
      await next((s) => s.examCount == 1);
      bloc.add(const LabOrderSubmitted());
      final ordered = await next(
        (s) =>
            s.action == LabAction.order && s.actionStatus == LoadStatus.success,
      );
      expect(
        ordered.data!.queue(LabQueueFilter.all).single.exam,
        'Examen fictif B',
      );
      expect(ordered.data!.entry!.params, isEmpty);
      expect(
        ordered.data!.tracks.single.requestId,
        ordered.data!.entry!.requestId,
      );
      expect(ordered.examNames, ['']);
      bloc.add(const LabCommentChanged('  Première ligne\nDeuxième ligne  '));
      await next((s) => s.comment.isNotEmpty);
      bloc.add(const LabResultSubmitted());
      final done = await next(
        (s) =>
            s.action == LabAction.result &&
            s.actionStatus == LoadStatus.success,
      );
      expect(done.data!.result!.text, 'Première ligne\nDeuxième ligne');
      expect(done.data!.result!.alarm, 'Résultat disponible');
      expect(done.data!.tracks, isEmpty);
    },
  );

  test('formulaire vide et espaces seuls : aucune demande créée', () async {
    bloc.add(const LabRequested());
    await next((s) => s.status == LoadStatus.success);
    bloc.add(const LabExamNameChanged(0, '  '));
    await next((s) => s.examNames.first == '  ');
    bloc.add(const LabOrderSubmitted());
    final failed = await next((s) => s.actionStatus == LoadStatus.failure);
    expect(failed.actionFailure!.message, 'Saisissez au moins un examen.');
    expect(
      await s.t.manager.db.select(s.t.manager.db.examRequests).get(),
      isEmpty,
    );
  });

  test('réouverture du formulaire : oublie les examens saisis', () async {
    bloc.add(const LabExamNameChanged(0, 'Examen fictif'));
    await next((s) => s.examCount == 1);
    bloc.add(const LabCatalogOpened());
    final opened = await next((s) => s.examCount == 0);
    expect(opened.examNames, ['']);
  });

  test('demander, saisir, valider : le résultat arrive au patient', () async {
    bloc.add(const LabRequested());
    final loaded = await next((x) => x.status == LoadStatus.success);
    final gly = loaded.data!.catalog.firstWhere((c) => c.name == 'Glycémie');
    bloc.add(LabExamsOrdered([gly.id], urgent: true));
    final ordered = await next(
      (x) => x.actionStatus == LoadStatus.success && x.data!.entry != null,
    );
    final param = ordered.data!.entry!.params.single;

    bloc.add(LabValueChanged(param.id, '200'));
    final typed = await next((x) => x.values.isNotEmpty);
    expect(typed.data!.entry!.params.single.alert, isTrue);

    bloc.add(const LabResultSubmitted());
    final done = await next(
      (x) =>
          x.action == LabAction.result && x.actionStatus == LoadStatus.success,
    );
    expect(done.data!.entry, isNull);
    expect(done.data!.result!.flags.single.$1, 'Glycémie 200');
    expect(done.values, isEmpty);
  });

  test(
    'recherche différée : seule la dernière saisie filtre le catalogue',
    () async {
      bloc.add(const LabRequested());
      final loaded = await next((s) => s.status == LoadStatus.success);
      final all = loaded.catalog;
      final gly = all.firstWhere((c) => c.name == 'Glycémie');
      bloc.add(LabCatalogExamToggled(gly.id));
      await next((s) => s.chosenExamIds.contains(gly.id));
      bloc.add(const LabCatalogQueryChanged('créa'));
      await Future<void>.delayed(const Duration(milliseconds: 180));
      expect(bloc.state.catalog, all);
      bloc.add(const LabCatalogQueryChanged('  GLYC  '));
      await Future<void>.delayed(const Duration(milliseconds: 180));
      expect(bloc.state.catalog, all);
      final filtered = await next((s) => s.catalogQuery == '  GLYC  ');
      expect(filtered.catalog, [gly]);
      bloc.add(const LabCatalogQueryChanged('inexistant'));
      await next((s) => s.catalogQuery == 'inexistant');
      expect(bloc.state.catalog, isEmpty);
      expect(bloc.state.chosenExamIds, {gly.id});
      bloc.add(const LabCatalogQueryChanged(''));
      await next((s) => s.catalogQuery.isEmpty);
      expect(bloc.state.catalog, all);
      expect(bloc.state.chosenExamIds, {gly.id});
    },
  );

  test(
    'réouverture du catalogue : efface filtre, choix et attente en cours',
    () async {
      bloc.add(const LabRequested());
      final loaded = await next((s) => s.status == LoadStatus.success);
      bloc.add(LabCatalogExamToggled(loaded.catalog.first.id));
      await next((s) => s.chosenExamIds.isNotEmpty);
      bloc.add(const LabCatalogQueryChanged('gly'));
      await next((s) => s.catalogQuery == 'gly');
      bloc.add(const LabCatalogQueryChanged('créa'));
      bloc.add(const LabCatalogOpened());
      await next((s) => s.catalogQuery.isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(bloc.state.catalogQuery, isEmpty);
      expect(bloc.state.catalog, loaded.catalog);
      expect(bloc.state.chosenExamIds, isEmpty);
    },
  );

  test('fermer le bloc annule la recherche en attente', () async {
    bloc.add(const LabCatalogQueryChanged('gly'));
    await Future<void>.delayed(Duration.zero);
    await bloc.close();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    expect(bloc.isClosed, isTrue);
  });

  test('demande de l’accueil : remplace la saisie précédente', () async {
    final source = labSource(s);
    final catalog = (await source.readData()).catalog;
    await source.requestExams([catalog[0].id, catalog[1].id], true);
    final loaded = await next(
      (s) =>
          s.status == LoadStatus.success &&
          s.data!.queue(LabQueueFilter.all).length == 2,
    );
    final previous = loaded.selectedId!;
    final target = loaded.data!
        .queue(LabQueueFilter.all)
        .firstWhere((r) => r.id != previous)
        .id;
    bloc.add(const LabCommentChanged('Commentaire précédent'));
    await next((s) => s.comment.isNotEmpty);
    s.clinical.openExamRequest(target);
    final selected = await next(
      (s) => s.status == LoadStatus.success && s.selectedId == target,
    );
    expect(selected.data!.entry!.requestId, target);
    expect(selected.values, isEmpty);
    expect(selected.comment, isEmpty);
  });

  test('aucune valeur : le résultat est refusé', () async {
    bloc.add(const LabRequested());
    final loaded = await next((x) => x.status == LoadStatus.success);
    final crea = loaded.data!.catalog.firstWhere((c) => c.name == 'Créatinine');
    bloc.add(LabExamsOrdered([crea.id], urgent: false));
    await next(
      (x) => x.actionStatus == LoadStatus.success && x.data!.entry != null,
    );
    bloc.add(const LabResultSubmitted());
    final failed = await next((x) => x.actionStatus == LoadStatus.failure);
    expect(failed.actionFailure!.message, 'Saisissez au moins une valeur.');
  });
}
