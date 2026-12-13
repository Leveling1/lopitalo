import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_local_datasource.dart';
import 'package:lopitalo/features/audit/data/repositories/audit_repository_impl.dart';
import 'package:lopitalo/features/audit/domain/usecases/get_audit_data.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import '../../support/clinic_stack.dart';

/// Vraie base SQLite chiffrée et compte fictif, comme les features cliniques.
class AuditTestStack {
  AuditTestStack(this.clinic);
  final ClinicStack clinic;
  late final source = AuditLocalDataSource(
    manager: clinic.t.manager,
    current: clinic.current,
    context: clinic.clinical,
  );
  late final repository = AuditRepositoryImpl(source);
  late final getData = GetAuditData(repository, clinic.current);
  late final getLog = GetAuditLog(repository, clinic.current);
  late final getAccesses = GetRecordAccesses(repository, clinic.current);
  late final getByAccount = GetAccessesByAccount(repository, clinic.current);
  late final getStay = GetStayHistory(repository, clinic.current);
  AuditBloc bloc() => AuditBloc(
    getAuditLog: getLog,
    getRecordAccesses: getAccesses,
    watch: WatchClinicalChanges(clinic.clinical),
  );
  static Future<AuditTestStack> create() async =>
      AuditTestStack(await ClinicStack.create());
  Future<void> dispose() => clinic.dispose();
}
