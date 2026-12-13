import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_local_datasource.dart';

import '../../support/clinic_stack.dart';

WardLocalDataSource wardSource(ClinicStack s, {DateTime? now}) =>
    WardLocalDataSource(
      manager: s.t.manager,
      writer: s.t.writer,
      reader: s.reader,
      context: s.clinical,
      now: now == null ? null : () => now,
    );
