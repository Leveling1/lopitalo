import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import '../../sync/data/local_engine/sync_test_stack.dart';
import '../../patients/patients_test_stack.dart';

ClinicalReader reader(SyncTestStack s) =>
    ClinicalReader(s.t.manager, s.clinical, s.current);
PatientsLocalDataSource patients(SyncTestStack s) => PatientsLocalDataSource(
  manager: s.t.manager,
  writer: s.t.writer,
  reader: reader(s),
  context: s.clinical,
  device: s.t.context,
  current: s.current,
  sessions: LocalSessionStore(s.t.manager, s.t.context),
);
VitalsLocalDataSource vitals(SyncTestStack s) => VitalsLocalDataSource(
  manager: s.t.manager,
  writer: s.t.writer,
  reader: reader(s),
  context: s.clinical,
  current: s.current,
);

void main() {
  test(
    'corrections hors ligne : partage et convergence sans doubler le relevé',
    () async {
      final a = await SyncTestStack.owner();
      final b = await SyncTestStack.fresh();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      final admission = await patients(a).admit(fakeAdmission());
      final first = vitals(a);
      await first.record({'temp': (39, null), 'bp': (120, 80)});
      final original = (await first.readData()).history.single;
      await b.join(a);
      b.current.value = a.current.value;
      await patients(b).openFile(admission);
      final second = vitals(b);
      await first.record({'temp': (37, null)}, readingId: original.id);
      await b.engine.start();
      final peer = (await a.transport.endpoints()).first;
      await b.engine.exchange(peer);
      expect(
        (await second.readData()).series
            .firstWhere((s) => s.code == 'temp')
            .values,
        [37],
      );
      await first.record({'temp': (38, null)}, readingId: original.id);
      await second.record({'temp': (36.5, null)}, readingId: original.id);
      await b.engine.exchange(peer);
      final dataA = await first.readData();
      final dataB = await second.readData();
      expect(dataA.history, dataB.history);
      expect(dataA.readingCount, 1);
      expect(dataB.readingCount, 1);
      expect(dataA.lastPressure, '120/80 mmHg');
      expect(await b.engine.exchange(peer), 0);
    },
  );
}
