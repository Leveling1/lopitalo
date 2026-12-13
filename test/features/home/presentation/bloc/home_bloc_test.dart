import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/home/data/repositories/home_repository_impl.dart';
import 'package:lopitalo/features/home/domain/usecases/home_usecases.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';

import '../../../../support/clinic_stack.dart';
import '../../../patients/patients_test_stack.dart';
import '../../home_test_stack.dart';
import '../../../lab/lab_test_stack.dart';

void main() {
  late ClinicStack s;
  late HomeBloc bloc;

  setUp(() async {
    s = await ClinicStack.create();
    final r = HomeRepositoryImpl(homeSource(s));
    bloc = HomeBloc(
      getHomeOverview: GetHomeOverview(r, s.current),
      openExam: OpenHomeExam(r, s.current),
      openPatient: OpenHomePatient(r, s.current),
      completeTask: CompleteHomeTask(r, s.current),
      watch: WatchClinicalChanges(s.clinical),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  test('une admission met l’accueil à jour', () async {
    bloc.add(const HomeRequested());
    await bloc.stream.firstWhere((x) => x.status == LoadStatus.success);
    await patientsSource(s).admit(fakeAdmission());
    final updated = await bloc.stream.firstWhere(
      (x) =>
          x.status == LoadStatus.success &&
          x.data!.serviceFigures.first.value == '1',
    );
    expect(updated.data!.flow.admissions.last, 1);
  });

  test(
    'examen touché : la demande précise passe par le contexte clinique',
    () async {
      await patientsSource(s).admit(fakeAdmission());
      final lab = labSource(s);
      final catalog = (await lab.readData()).catalog;
      await lab.requestExams([catalog[0].id, catalog[1].id], true);
      final overview = await homeSource(s).readOverview();
      final request = overview.urgentQueue.last;
      bloc.add(HomeExamOpened(request.requestId));
      await bloc.stream.firstWhere((s) => s.examStatus == LoadStatus.success);
      expect(s.clinical.examRequestId, request.requestId);
      expect((await lab.readData()).entry!.requestId, request.requestId);
      s.clinical.clear();
      expect(s.clinical.examRequestId, isNull);
    },
  );

  test('examen disparu : aucune navigation vers une autre demande', () async {
    bloc.add(const HomeExamOpened('absent'));
    await bloc.stream.firstWhere((s) => s.examStatus == LoadStatus.failure);
    expect(s.clinical.examRequestId, isNull);
  });

  test('patient touché : il devient le dossier ouvert', () async {
    await patientsSource(s).admit(fakeAdmission());
    final admissionId = s.clinical.admissionId;
    final patientId = s.clinical.patientId!;
    s.clinical.clear();
    bloc.add(HomePatientOpened(patientId, admissionId));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(s.clinical.admissionId, admissionId);
  });
}
