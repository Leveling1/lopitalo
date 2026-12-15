import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import 'package:lopitalo/features/vitals/data/repositories/vitals_repository_impl.dart';
import 'package:lopitalo/features/vitals/domain/usecases/vitals_usecases.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';

import '../../../../support/clinic_stack.dart';
import '../../../patients/patients_test_stack.dart';

void main() {
  late ClinicStack s;
  late VitalsBloc bloc;

  setUp(() async {
    s = await ClinicStack.create();
    final r = VitalsRepositoryImpl(
      VitalsLocalDataSource(
        manager: s.t.manager,
        writer: s.t.writer,
        reader: s.reader,
        context: s.clinical,
        current: s.current,
      ),
    );
    bloc = VitalsBloc(
      getVitalsData: GetVitalsData(r, s.current),
      record: RecordVitals(r, s.current),
      watch: WatchClinicalChanges(s.clinical),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<VitalsState> next(bool Function(VitalsState) test) =>
      bloc.stream.firstWhere(test);

  test("ouvrir un dossier recharge les constantes ; la saisie s'interprète, "
      "puis s'enregistre", () async {
    await patientsSource(s).admit(fakeAdmission());
    final loaded = await next(
      (x) => x.status == LoadStatus.success && x.data != null,
    );
    expect(loaded.data!.readingCount, 0);

    bloc.add(const VitalInputChanged('temp', '39'));
    final typed = await next((x) => x.entries['temp'] == '39');
    expect(
      typed.data!.inputs.firstWhere((f) => f.code == 'temp').alert,
      isTrue,
    );

    bloc.add(const VitalsSubmitted());
    final saved = await next((x) => x.submitStatus == LoadStatus.success);
    expect(saved.data!.readingCount, 1);
    expect(saved.entries, isEmpty);
    final temperature = saved.data!.inputs.firstWhere((f) => f.code == 'temp');
    expect(temperature.placeholder, '39,0');
    expect(temperature.value, isEmpty);
    bloc.add(const VitalsSubmitted());
    final empty = await next((x) => x.submitStatus == LoadStatus.failure);
    expect(empty.submitFailure!.message, contains('au moins une'));
    expect(empty.data!.readingCount, 1);
  });

  test('relevé vide : message', () async {
    await patientsSource(s).admit(fakeAdmission());
    await next((x) => x.status == LoadStatus.success && x.data != null);
    bloc.add(const VitalsSubmitted());
    final failed = await next((x) => x.submitStatus == LoadStatus.failure);
    expect(failed.submitFailure!.message, contains('au moins une'));
  });

  test('tension : deux saisies distinctes, enregistrées ensemble', () async {
    await patientsSource(s).admit(fakeAdmission());
    await next((x) => x.status == LoadStatus.success && x.data != null);
    bloc.add(const VitalPressureChanged('bp', '80', systolic: false));
    await next((x) => x.entries['bp'] == ' / 80');
    bloc.add(const VitalsSubmitted());
    final failed = await next((x) => x.submitStatus == LoadStatus.failure);
    expect(failed.submitFailure!.message, contains('illisible'));
    expect(failed.data!.readingCount, 0);

    bloc.add(const VitalPressureChanged('bp', '120', systolic: true));
    final typed = await next((x) => x.entries['bp'] == '120 / 80');
    final field = typed.data!.inputs.firstWhere((f) => f.code == 'bp');
    expect(field.systolic, '120');
    expect(field.diastolic, '80');
    expect(field.alert, isFalse);
    bloc.add(const VitalsSubmitted());
    final saved = await next((x) => x.submitStatus == LoadStatus.success);
    expect(saved.data!.lastPressure, '120/80 mmHg');
    expect(saved.data!.readingCount, 1);
  });
}
