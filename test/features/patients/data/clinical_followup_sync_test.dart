import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/patients/domain/entities/clinical_followup.dart';
import '../../sync/data/local_engine/sync_test_stack.dart';
import '../patients_test_stack.dart';

PatientsLocalDataSource source(SyncTestStack s) => PatientsLocalDataSource(
  manager: s.t.manager,
  writer: s.t.writer,
  reader: ClinicalReader(s.t.manager, s.clinical, s.current),
  context: s.clinical,
  device: s.t.context,
  current: s.current,
  sessions: LocalSessionStore(s.t.manager, s.t.context),
);

void main() {
  test(
    'partage les corrections et converge après deux corrections hors ligne',
    () async {
      final a = await SyncTestStack.owner();
      final b = await SyncTestStack.fresh();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      final first = source(a);
      final id = await first.admit(fakeAdmission());
      await first.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Traitement fictif initial',
          ClinicalSection.monitoring: 'Surveillance fictive',
        }),
      );
      await b.join(a);
      b.current.value = a.current.value;
      final second = source(b);
      final entry = (await first.readData(id)).selected!.clinicalSummary
          .firstWhere((e) => e.section == ClinicalSection.treatment);
      await first.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Correction fictive A',
        }, editEntryId: entry.id),
      );
      await b.engine.start();
      await b.engine.exchange((await a.transport.endpoints()).first);
      expect(
        (await second.readData(id)).selected!.clinicalSummary
            .firstWhere((e) => e.section == entry.section)
            .content,
        'Correction fictive A',
      );
      await first.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Correction concurrente A',
        }, editEntryId: entry.id),
      );
      await second.addClinicalFollowup(
        ClinicalFollowupInput(id, {
          ClinicalSection.treatment: 'Correction concurrente B',
        }, editEntryId: entry.id),
      );
      await b.engine.exchange((await a.transport.endpoints()).first);
      final fileA = (await first.readData(id)).selected!;
      final fileB = (await second.readData(id)).selected!;
      expect(fileA.clinicalSheets, fileB.clinicalSheets);
      expect(fileA.clinicalSheets, hasLength(1));
      expect(fileA.clinicalHistory, hasLength(2));
      expect(await b.engine.exchange((await a.transport.endpoints()).first), 0);
    },
  );
}
