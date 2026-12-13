import 'package:lopitalo/core/database/services/care_task_store.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_local_datasource.dart';

import '../../support/clinic_stack.dart';

HandoverLocalDataSource handoverSource(
  ClinicStack s, {
  DateTime Function()? now,
}) => HandoverLocalDataSource(
  manager: s.t.manager,
  writer: s.t.writer,
  reader: s.reader,
  context: s.clinical,
  current: s.current,
  sessions: s.sessions,
  tasks: CareTaskStore(s.t.manager, s.t.writer),
  now: now,
);
