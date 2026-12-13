import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';

import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';

void main() {
  late ClinicStack s;
  late VitalsLocalDataSource source;

  setUp(() async {
    s = await ClinicStack.create();
    source = VitalsLocalDataSource(
      manager: s.t.manager,
      writer: s.t.writer,
      reader: s.reader,
      context: s.clinical,
      current: s.current,
    );
  });
  tearDown(() async => s.dispose());

  test('aucun dossier ouvert : refus', () async {
    await expectLater(
      source.readData(),
      throwsA(isA<NoOpenPatientException>()),
    );
  });

  test('enregistre un relevé, le lit en courbe et en tableau', () async {
    final admission = await patientsSource(s).admit(fakeAdmission());
    expect(s.clinical.admissionId, admission);
    var data = await source.readData();
    expect(data.readingCount, 0);
    expect(data.inputs.first.code, 'temp');
    expect(data.inputs.map((f) => f.code), isNot(contains('pain')));
    expect(data.painEnabled, isTrue);

    final changes = <ClinicalChange>[];
    final sub = s.clinical.changes.listen(changes.add);
    await source.record({
      'temp': (38.6, null),
      'bp': (135, 85),
      'pulse': (96, null),
      'pain': (3, null),
    });
    await pumpEventQueue();
    await sub.cancel();
    expect(changes, contains(ClinicalChange.data));

    data = await source.readData();
    expect(data.readingCount, 1);
    expect(data.tableHeaders.first, '°C');
    final (_, cells) = data.tableRows.single;
    expect(cells.first, ('38,6', true));
    expect(data.lastPressure, '135/85 mmHg');
    expect(data.pain, 3);
    final temp = data.series.firstWhere((x) => x.code == 'temp');
    expect(temp.values, [38.6]);
    expect(temp.min, lessThanOrEqualTo(36));
    expect(data.history.single.author, isNotEmpty);
  });
}
