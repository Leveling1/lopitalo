import 'package:lopitalo/core/database/services/care_task_store.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_local_datasource.dart';

import '../../support/clinic_stack.dart';

HomeLocalDataSource homeSource(ClinicStack s, {DateTime Function()? now}) =>
    HomeLocalDataSource(
      manager: s.t.manager,
      reader: s.reader,
      context: s.clinical,
      current: s.current,
      sessions: s.sessions,
      tasks: CareTaskStore(s.t.manager, s.t.writer),
      now: now,
    );
