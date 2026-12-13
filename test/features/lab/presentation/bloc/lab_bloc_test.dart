import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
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
