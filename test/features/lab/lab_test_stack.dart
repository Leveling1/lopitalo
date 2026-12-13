import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_local_datasource.dart';

import '../../support/clinic_stack.dart';

LabLocalDataSource labSource(ClinicStack s, {DateTime Function()? now}) =>
    LabLocalDataSource(
      manager: s.t.manager,
      writer: s.t.writer,
      reader: s.reader,
      context: s.clinical,
      current: s.current,
      now: now,
    );
