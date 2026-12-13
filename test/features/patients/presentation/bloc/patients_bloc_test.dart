import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:flutter_test/flutter_test.dart';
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
    'les admissions du jour incluent les sorties et gardent le filtre après relecture',
    () async {
      final source = patientsSource(s);
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final oldId = await source.admit(fakeAdmission());
      await s.t.writer.update('admissions', oldId, {'admitted_at': yesterday});
      final todayId = await source.admit(fakeAdmission());
      await source.discharge(todayId, 'Sorti');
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
      bloc.add(PatientsRequested(scope: PatientScope()));
      final all = await next(
        (x) =>
            x.status == LoadStatus.success &&
            x.data!.service != 'Tout l’hôpital',
      );
      expect(all.data!.patients.map((p) => p.admissionId), [oldId]);
    },
  );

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

  test('nom manquant : message, rien n’est écrit', () async {
    bloc.add(const PatientsRequested());
    await next((x) => x.status == LoadStatus.success);
    bloc.add(PatientAdmitted(fakeAdmission(lastName: ' ')));
    final failed = await next((x) => x.actionStatus == LoadStatus.failure);
    expect(failed.actionFailure!.message, contains('nom'));
  });
}
