import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_local_datasource.dart';

import '../../support/clinic_stack.dart';

AlertsLocalDataSource alertsSource(ClinicStack s, {DateTime Function()? now}) =>
    AlertsLocalDataSource(
      manager: s.t.manager,
      writer: s.t.writer,
      reader: s.reader,
      context: s.clinical,
      current: s.current,
      now: now,
    );
