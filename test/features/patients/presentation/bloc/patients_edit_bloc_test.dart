import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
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
    'le motif corrigé reste visible même avec un diagnostic actif',
    () async {
      final source = patientsSource(s);
      final id = await source.admit(fakeAdmission());
      final patient =
          (await s.t.manager.db.select(s.t.manager.db.patients).get()).single;
      final diagnosisId = await s.t.writer.insert('diagnoses', {
        'patient_id': patient.id,
        'admission_id': id,
        'label': 'Diagnostic fictif distinct',
        'is_primary': true,
        'diagnosed_at': DateTime.now().toUtc(),
      });
      bloc.add(const PatientsRequested());
      final loaded = await next((x) => x.status == LoadStatus.success);
      final previous = loaded.data!.selected!.editInput!;
      bloc.add(
        PatientUpdated(
          PatientEditInput(
            admissionId: id,
            lastName: previous.lastName,
            firstName: previous.firstName,
            sex: previous.sex,
            age: previous.age,
            contactPhone: previous.contactPhone,
            reason: 'Motif fictif corrigé',
          ),
        ),
      );
      final saved = await next((x) => x.actionStatus == LoadStatus.success);
      expect(saved.data!.selected!.editInput!.reason, 'Motif fictif corrigé');
      expect(saved.data!.selected!.diagnosis, 'Motif fictif corrigé');
      expect(saved.data!.patients.single.diagnosis, 'Motif fictif corrigé');
      expect(saved.results!.single.diagnosis, 'Motif fictif corrigé');
      final reopened = await source.readData(id);
      expect(reopened.selected!.diagnosis, 'Motif fictif corrigé');
      final diagnosis =
          (await s.t.manager.db.select(s.t.manager.db.diagnoses).get()).single;
      expect(diagnosis.id, diagnosisId);
      expect(diagnosis.label, 'Diagnostic fictif distinct');
    },
  );

  test(
    'la modification recharge le dossier et recalcule la recherche',
    () async {
      final id = await patientsSource(s).admit(fakeAdmission());
      bloc.add(const PatientsRequested());
      await next((x) => x.status == LoadStatus.success);
      bloc.add(const PatientsSearchChanged('testeur'));
      await next((x) => x.query == 'testeur');
      bloc.add(
        PatientUpdated(
          PatientEditInput(
            admissionId: id,
            lastName: 'Fictif',
            firstName: 'Exemple',
            sex: 1,
            age: '35',
            contactPhone: null,
            reason: 'Motif fictif',
          ),
        ),
      );
      final updated = await next(
        (x) =>
            x.action == PatientAction.edit &&
            x.actionStatus == LoadStatus.success,
      );
      expect(updated.data!.selected!.name, 'Fictif Exemple');
      expect(updated.selectedId, id);
      expect(updated.results, isEmpty);
      bloc.add(
        PatientUpdated(
          PatientEditInput(
            admissionId: id,
            lastName: '',
            firstName: 'Exemple',
            sex: 1,
            age: '35',
            contactPhone: null,
            reason: 'Motif fictif',
          ),
        ),
      );
      final failed = await next((x) => x.actionStatus == LoadStatus.failure);
      expect(failed.actionFailure, isNotNull);
      expect(failed.data!.selected!.name, 'Fictif Exemple');
    },
  );

  test('la correction recharge la fiche existante et le résumé', () async {
    final source = patientsSource(s);
    final id = await source.admit(fakeAdmission());
    await source.addClinicalFollowup(
      ClinicalFollowupInput(id, {
        ClinicalSection.diagnosis: 'Diagnostic fictif initial',
      }),
    );
    bloc.add(const PatientsRequested());
    final loaded = await next((x) => x.status == LoadStatus.success);
    final entry = loaded.data!.selected!.clinicalSummary.single;
    bloc.add(
      ClinicalFollowupAdded(
        ClinicalFollowupInput(id, {
          entry.section: 'Diagnostic fictif corrigé',
        }, editEntryId: entry.id),
      ),
    );
    final saved = await next((x) => x.actionStatus == LoadStatus.success);
    expect(saved.data!.selected!.clinicalSheets, hasLength(1));
    expect(
      saved.data!.selected!.clinicalSummary.single.content,
      'Diagnostic fictif corrigé',
    );
    expect(saved.data!.selected!.clinicalHistory.single.id, entry.id);
  });

  test('le changement de statut recharge la priorité dans la liste', () async {
    final id = await patientsSource(s).admit(fakeAdmission());
    bloc.add(const PatientsRequested());
    final loaded = await next((x) => x.status == LoadStatus.success);
    final file = loaded.data!.selected!;
    final level = file.priorityLevels.firstWhere(
      (l) => l.id != file.priorityId,
    );
    bloc.add(
      ClinicalFollowupAdded(
        ClinicalFollowupInput(id, {}, priorityId: level.id),
      ),
    );
    final saved = await next((x) => x.actionStatus == LoadStatus.success);
    expect(saved.data!.selected!.priority, level.label);
    expect(saved.data!.patients.single.priority, level.label);
  });
}
