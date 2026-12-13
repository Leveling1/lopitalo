import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_local_datasource.dart';
import 'package:lopitalo/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:lopitalo/features/settings/domain/usecases/get_settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/settings_usecases.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import '../../support/clinic_stack.dart';

/// Vraie base SQLite chiffrée ; uniquement des comptes et données fictifs.
class SettingsTestStack {
  SettingsTestStack(this.clinic);
  final ClinicStack clinic;
  late final source = SettingsLocalDataSource(
    manager: clinic.t.manager,
    writer: clinic.t.writer,
    current: clinic.current,
    context: clinic.clinical,
  );
  late final repository = SettingsRepositoryImpl(source);
  late final getData = GetSettingsData(repository, clinic.current);
  late final savePriorities = SavePriorities(repository, clinic.current);
  late final savePriority = SavePriority(repository, clinic.current);
  late final saveRole = SaveSettingsRole(repository, clinic.current);
  late final setTextSize = SetSettingsTextSize(repository, clinic.current);
  late final saveShifts = SaveShiftHours(repository, clinic.current);
  SettingsBloc bloc() => SettingsBloc(
    getData: getData,
    saveService: SaveSettingsService(repository, clinic.current),
    savePriorities: savePriorities,
    saveRole: saveRole,
    setTextSize: setTextSize,
    saveShifts: saveShifts,
    watch: WatchClinicalChanges(clinic.clinical),
  );
  void permissions(Set<String> permissions) {
    final old = clinic.current.value;
    clinic.current.value = CurrentAccount(
      accountId: old.accountId,
      establishmentId: old.establishmentId,
      permissions: permissions,
      wholeEstablishment: old.wholeEstablishment,
      unitIds: old.unitIds,
      isOwner: old.isOwner,
    );
  }

  static Future<SettingsTestStack> create() async =>
      SettingsTestStack(await ClinicStack.create());
  Future<void> dispose() => clinic.dispose();
}
