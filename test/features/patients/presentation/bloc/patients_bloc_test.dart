import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';

import '../../../../support/clinic_stack.dart';
import '../../patients_test_stack.dart';

void main() {
  late ClinicStack s;
  late PatientsBloc bloc;

  setUp(() async {
    s = await ClinicStack.create();
    final r = PatientsRepositoryImpl(patientsSource(s));
    bloc = PatientsBloc(
      getPatientsData: GetPatientsData(r, s.current),
      openFile: OpenPatientFile(r, s.current),
      admit: AdmitPatient(r, s.current),
      markSeen: MarkPatientSeen(r, s.current),
      addClinicalFollowup: AddClinicalFollowup(r, s.current),
      updatePatient: UpdatePatient(r, s.current),
      discharge: DischargePatient(r, s.current),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<PatientsState> next(bool Function(PatientsState) test) =>
      bloc.stream.firstWhere(test);

  test(
    'les admissions du jour excluent les sorties et gardent le filtre après relecture',
    () async {
      final source = patientsSource(s);
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final oldId = await source.admit(fakeAdmission());
      await s.t.writer.update('admissions', oldId, {'admitted_at': yesterday});
      final endedId = await source.admit(fakeAdmission());
      await source.discharge(endedId, 'Sorti');
      final todayId = await source.admit(fakeAdmission());
      bloc.add(
        PatientsRequested(
          scope: PatientScope(hospital: true, period: 'admissions'),
        ),
      );
      final today = await next((x) => x.status == LoadStatus.success);
      expect(today.data!.patients.map((p) => p.admissionId), [todayId]);
      expect(today.data!.service, 'Tout l’hôpital');
      bloc.add(const PatientsRequested());
      final again = await next((x) => x.status == LoadStatus.success);
      expect(again.data!.patients.map((p) => p.admissionId), [todayId]);
      bloc.add(
        PatientsRequested(
          scope: PatientScope(hospital: true, period: 'discharges'),
        ),
      );
      final out = await next(
        (x) =>
            x.status == LoadStatus.success &&
            x.data!.listTitle == 'Sorties d’aujourd’hui',
      );
      expect(out.data!.archives, hasLength(1));
      expect(out.data!.patients, isEmpty);
      bloc.add(PatientsRequested(scope: PatientScope()));
      final all = await next(
        (x) =>
            x.status == LoadStatus.success &&
            x.data!.service != 'Tout l’hôpital',
      );
      expect(
        all.data!.patients.map((p) => p.admissionId),
        unorderedEquals([oldId, todayId]),
      );
    },
  );

  test(
    'croise statut et service et conserve le filtre après relecture',
    () async {
      final source = patientsSource(s);
      final active = await source.admit(fakeAdmission());
      final ended = await source.admit(fakeAdmission());
      await source.discharge(ended, 'Sorti');
      final units = await s.reader.careUnits();
      final first = units.first;
      final other = units.last;
      await s.t.writer.update('admissions', ended, {'unit_id': other.id});

      bloc.add(PatientsRequested(scope: PatientScope(hospital: true)));
      final all = await next((x) => x.status == LoadStatus.success);
      expect(all.data!.patients.single.admissionId, active);
      expect(all.data!.archiveCount, 1);
      expect(all.data!.services.length, units.length);

      bloc.add(PatientsFilterChanged(serviceId: first.id));
      final filtered = await next(
        (x) =>
            x.status == LoadStatus.success &&
            x.data!.selectedService == first.id,
      );
      expect(filtered.data!.patients.single.admissionId, active);
      expect(filtered.data!.archives, isEmpty);
      expect(s.clinical.unitId, isNull);

      bloc.add(const PatientsFilterChanged(archived: true));
      final empty = await next(
        (x) => x.status == LoadStatus.success && x.data!.showArchives,
      );
      expect(empty.data!.showArchives, isTrue);
      expect(empty.data!.selectedService, first.id);

      bloc.add(PatientsFilterChanged(serviceId: other.id));
      final archived = await next(
        (x) =>
            x.status == LoadStatus.success &&
            x.data!.selectedService == other.id,
      );
      expect(archived.data!.showArchives, isTrue);
      expect(archived.data!.patients, isEmpty);
      expect(archived.data!.archives.single.outcome, 'Sorti');
      bloc.add(const PatientsRequested());
      final refreshed = await next((x) => x.status == LoadStatus.success);
      expect(refreshed.data!.selectedService, other.id);
      expect(refreshed.data!.showArchives, isTrue);
      expect(refreshed.data!.archives, hasLength(1));

      bloc.add(const PatientsFilterChanged(serviceId: '', archived: false));
      final reset = await next(
        (x) =>
            x.status == LoadStatus.success &&
            x.data!.selectedService.isEmpty &&
            !x.data!.showArchives,
      );
      expect(reset.data!.selectedService, isEmpty);
      expect(reset.data!.patients.single.admissionId, active);
    },
  );

  for (final period in ['', 'discharges']) {
    test('ouvre le séjour archivé choisi ($period)', () async {
      final source = patientsSource(s);
      final first = await source.admit(fakeAdmission(lastName: 'Fictif Alpha'));
      await source.discharge(first, 'Sorti');
      final second = await source.admit(fakeAdmission(lastName: 'Fictif Beta'));
      await source.discharge(second, 'Sorti');
      bloc.add(
        PatientsRequested(
          scope: PatientScope(hospital: true, period: period, archived: true),
        ),
      );
      await next((x) => x.status == LoadStatus.success);
      bloc.add(PatientSelected(first));
      await next(
        (x) => x.status == LoadStatus.success && x.selectedId == first,
      );
      // L'écran détail trace son ouverture pendant le changement de fiche.
      bloc.add(PatientSelected(second));
      bloc.add(const PatientFileOpened());
      final selected = await next(
        (x) => x.status == LoadStatus.success && x.selectedId == second,
      );
      expect(selected.data!.selected!.name, 'Fictif Beta Paul');
      expect(selected.data!.selected!.archived, isTrue);
      expect(s.clinical.admissionId, second);
      expect(
        selected.data!.archives.map((s) => s.admissionId),
        contains(first),
      );
      expect(
        selected.data!.listTitle,
        period.isEmpty ? 'Patients' : 'Sorties d’aujourd’hui',
      );
    });
  }

  group('la fiche affichée est toujours celle du dossier ouvert', () {
    late PatientsBloc live;
    setUp(() {
      final r = PatientsRepositoryImpl(patientsSource(s));
      live = PatientsBloc(
        getPatientsData: GetPatientsData(r, s.current),
        openFile: OpenPatientFile(r, s.current),
        admit: AdmitPatient(r, s.current),
        markSeen: MarkPatientSeen(r, s.current),
        addClinicalFollowup: AddClinicalFollowup(r, s.current),
        updatePatient: UpdatePatient(r, s.current),
        discharge: DischargePatient(r, s.current),
        watch: WatchClinicalChanges(s.clinical),
      );
    });
    tearDown(() => live.close());

    test(
      'après une admission, alors qu’un autre dossier était ouvert',
      () async {
        final source = patientsSource(s);
        final first = await source.admit(
          fakeAdmission(lastName: 'Fictif Alpha'),
        );
        live.add(PatientSelected(first));
        await live.stream.firstWhere((x) => x.selectedId == first);

        live.add(PatientAdmitted(fakeAdmission(lastName: 'Fictif Beta')));
        final admitted = await live.stream.firstWhere(
          (x) =>
              x.action == PatientAction.admit &&
              x.actionStatus == LoadStatus.success,
        );
        // L'écran passe alors à la fiche, qui trace son ouverture.
        live.add(const PatientFileOpened());
        await Future<void>.delayed(const Duration(milliseconds: 500));
        expect(admitted.data!.selected!.name, 'Fictif Beta Paul');
        expect(live.state.data!.selected!.name, 'Fictif Beta Paul');
        expect(s.clinical.admissionId, live.state.data!.selected!.admissionId);
        expect(s.clinical.admissionId, isNot(first));
      },
    );

    test(
      'ouverte depuis une alerte pendant que la liste est en retard',
      () async {
        final source = patientsSource(s);
        final first = await source.admit(
          fakeAdmission(lastName: 'Fictif Alpha'),
        );
        final second = await source.admit(
          fakeAdmission(lastName: 'Fictif Beta'),
        );
        live.add(PatientSelected(first));
        await live.stream.firstWhere(
          (x) => x.selectedId == first && x.status == LoadStatus.success,
        );
        s.clinical.openPatient(
          (await s.reader.stay(second)).patient.id,
          admissionId: second,
        );
        live.add(const PatientFileOpened());
        await Future<void>.delayed(const Duration(milliseconds: 500));
        expect(s.clinical.admissionId, second);
        expect(live.state.data!.selected!.admissionId, second);
      },
    );
  });

  test('admet un patient puis le fait sortir', () async {
    bloc.add(const PatientsRequested());
    await next((x) => x.status == LoadStatus.success);
    bloc.add(PatientAdmitted(fakeAdmission()));
    final admitted = await next(
      (x) =>
          x.action == PatientAction.admit &&
          x.actionStatus == LoadStatus.success,
    );
    expect(admitted.data!.patients, hasLength(1));
    expect(admitted.data!.selected!.admissionId, admitted.selectedId);

    bloc.add(const PatientDischarged('Sorti'));
    final out = await next(
      (x) =>
          x.action == PatientAction.discharge &&
          x.actionStatus == LoadStatus.success,
    );
    expect(out.data!.patients, isEmpty);
  });

  test('après une sortie, le dossier affiché reste celui du sorti', () async {
    final source = patientsSource(s);
    await source.admit(fakeAdmission());
    final leaving = await source.admit(fakeAdmission());
    bloc.add(PatientSelected(leaving));
    await next((x) => x.data?.selected?.admissionId == leaving && !x.opening);
    bloc.add(const PatientDischarged('Sorti'));
    final out = await next(
      (x) =>
          x.action == PatientAction.discharge &&
          x.actionStatus == LoadStatus.success,
    );
    expect(out.data!.selected!.admissionId, leaving);
    expect(out.data!.selected!.archived, isTrue);
  });

  for (final input in [fakeAdmission(age: ''), fakeAdmission(sex: -1)]) {
    test(
      'admission finale incomplète : rien n’est écrit ${input.props}',
      () async {
        bloc.add(const PatientsRequested());
        await next((x) => x.status == LoadStatus.success);
        bloc.add(PatientAdmitted(input));
        await next((x) => x.actionStatus == LoadStatus.failure);
        final db = s.t.manager.db;
        expect(await db.select(db.patients).get(), isEmpty);
        expect(await db.select(db.admissions).get(), isEmpty);
      },
    );
  }

  test('recalcule la recherche après admission et sortie', () async {
    bloc.add(const PatientsRequested());
    await next((s) => s.status == LoadStatus.success);
    bloc.add(const PatientsSearchChanged('testeur'));
    await next((s) => s.query == 'testeur');
    expect(bloc.state.results, isEmpty);
    bloc.add(PatientAdmitted(fakeAdmission()));
    final admitted = await next((s) => s.actionStatus == LoadStatus.success);
    expect(admitted.results, hasLength(1));
    bloc.add(const PatientDischarged('Sorti'));
    final discharged = await next(
      (s) => s.actionStatus == LoadStatus.success && s.data!.patients.isEmpty,
    );
    expect(discharged.query, 'testeur');
    expect(discharged.results, isEmpty);
  });

  test(
    'le suivi clinique valide recharge le résumé et une saisie vide échoue',
    () async {
      final id = await patientsSource(s).admit(fakeAdmission());
      bloc.add(const PatientsRequested());
      await next((x) => x.status == LoadStatus.success);
      bloc.add(
        ClinicalFollowupAdded(
          ClinicalFollowupInput(id, {
            ClinicalSection.subjective: 'Plainte fictive',
          }),
        ),
      );
      final saved = await next(
        (x) =>
            x.action == PatientAction.clinical &&
            x.actionStatus == LoadStatus.success,
      );
      expect(
        saved.data!.selected!.clinicalSummary.single.content,
        'Plainte fictive',
      );
      bloc.add(ClinicalFollowupAdded(ClinicalFollowupInput(id, {})));
      final failed = await next((x) => x.actionStatus == LoadStatus.failure);
      expect(failed.actionFailure!.message, contains('rubrique'));
      expect(failed.data!.selected!.clinicalHistory, hasLength(1));
    },
  );

  test('nom manquant : message, rien n’est écrit', () async {
    bloc.add(const PatientsRequested());
    await next((x) => x.status == LoadStatus.success);
    bloc.add(PatientAdmitted(fakeAdmission(lastName: ' ')));
    final failed = await next((x) => x.actionStatus == LoadStatus.failure);
    expect(failed.actionFailure!.message, contains('nom'));
  });
}
