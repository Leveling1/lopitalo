import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'package:lopitalo/features/users/data/repositories/users_repository_impl.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import '../../../patients/patients_test_stack.dart';
import '../../../ward/ward_test_stack.dart';
import '../../settings_test_stack.dart';

void main() {
  late SettingsTestStack s;
  setUp(() async => s = await SettingsTestStack.create());
  tearDown(() => s.dispose());

  test(
    'un rôle enregistré devient utilisable sans rouvrir Personnel',
    () async {
      final clinic = s.clinic;
      final repository = UsersRepositoryImpl(
        UsersLocalDataSource(
          manager: clinic.t.manager,
          writer: clinic.t.writer,
          sessions: clinic.sessions,
        ),
      );
      final bloc = UsersBloc(
        getStaffData: GetStaffData(repository, clinic.current),
        createAccount: CreateStaffAccount(repository, clinic.current),
        issueCode: IssueActivationCode(repository, clinic.current),
        setSuspended: SetAccountSuspended(repository, clinic.current),
        watch: WatchClinicalChanges(clinic.clinical),
      );
      addTearDown(bloc.close);
      final loaded = bloc.stream.firstWhere(
        (state) => state.status == LoadStatus.success,
      );
      bloc.add(const UsersRequested());
      await loaded;
      final updated = bloc.stream.firstWhere(
        (state) => state.data?.roles.contains('Rôle ajouté fictif') == true,
      );
      final accessChanged = clinic.clinical.changes.firstWhere(
        (c) => c == ClinicalChange.access,
      );
      await s.saveRole(
        const SettingsRole(
          id: '',
          name: 'Rôle ajouté fictif',
          permissions: {Permissions.patientRead},
        ),
      );
      await accessChanged.timeout(const Duration(seconds: 5));
      final state = await updated.timeout(const Duration(seconds: 5));
      final index = state.data!.roles.indexOf('Rôle ajouté fictif');
      final created = bloc.stream.firstWhere((state) => state.issued != null);
      bloc.add(
        UsersAccountCreated(
          NewStaff(
            lastName: 'Fictif',
            firstName: 'Test',
            phone: null,
            roleId: state.data!.roleIds[index],
            unitIds: {state.data!.serviceIds.first},
          ),
        ),
      );
      await created.timeout(const Duration(seconds: 5));
    },
  );

  test('couleur seule puis délai actualisent le dossier et le plan', () async {
    final clinic = s.clinic;
    final source = patientsSource(clinic);
    await source.admit(fakeAdmission(level: 0));
    final repository = PatientsRepositoryImpl(source);
    final bloc = PatientsBloc(
      getPatientsData: GetPatientsData(repository, clinic.current),
      openFile: OpenPatientFile(repository, clinic.current),
      admit: AdmitPatient(repository, clinic.current),
      markSeen: MarkPatientSeen(repository, clinic.current),
      addClinicalFollowup: AddClinicalFollowup(repository, clinic.current),
      updatePatient: UpdatePatient(repository, clinic.current),
      discharge: DischargePatient(repository, clinic.current),
      watch: WatchClinicalChanges(clinic.clinical),
    );
    addTearDown(bloc.close);
    final loaded = bloc.stream.firstWhere(
      (state) => state.status == LoadStatus.success,
    );
    bloc.add(const PatientsRequested());
    final initial = await loaded;
    final oldPlan = await wardSource(clinic).readPlan();
    final level = (await s.source.readSettingsData()).levels.first;
    final tone = level.tone == PriorityTone.urgent
        ? PriorityTone.watch
        : PriorityTone.urgent;
    final changed = bloc.stream.firstWhere(
      (state) => state.data?.patients.first.tone == tone,
    );
    await s.source.savePriority(
      AlarmLevel(
        level.label,
        tone,
        level.delay,
        id: level.id,
        delayMinutes: level.delayMinutes,
      ),
    );
    final recolored = await changed.timeout(const Duration(seconds: 5));
    expect(recolored.data!.patients, isNot(initial.data!.patients));
    expect(recolored.data!.selected!.tone, tone);
    final newPlan = await wardSource(clinic).readPlan();
    expect(newPlan, isNot(oldPlan));
    expect(newPlan.details.values.first.tone, tone);
    final detail = recolored.data!.selected!.alarmDetail;
    final delayChanged = bloc.stream.firstWhere(
      (state) => state.data?.selected?.alarmDetail != detail,
    );
    await s.source.savePriority(
      AlarmLevel(level.label, tone, '37 min', id: level.id, delayMinutes: 37),
    );
    final delayed = await delayChanged.timeout(const Duration(seconds: 5));
    expect(delayed.data!.selected!.alarmDetail, isNot(detail));
    expect(
      (await wardSource(clinic).readPlan()).details.values.first.alarmDetail,
      isNot(newPlan.details.values.first.alarmDetail),
    );
  });

  test(
    'les paramètres séparent services et lits sans rubrique sécurité',
    () async {
      final data = await s.source.readSettingsData();
      final entries = data.groups.expand((g) => g.entries);
      expect(entries.any((e) => e.topic == SettingTopic.security), isFalse);
      expect(
        entries.singleWhere((e) => e.topic == SettingTopic.services).label,
        'Services',
      );
      expect(
        entries.singleWhere((e) => e.topic == SettingTopic.structure).label,
        'Salles et lits',
      );
    },
  );

  test(
    'un service créé puis renommé reste identifié dans les paramètres',
    () async {
      final bloc = s.bloc();
      addTearDown(bloc.close);
      final updated = bloc.stream.firstWhere(
        (state) =>
            state.data?.services.any(
              (u) => u.name == 'Service fictif ajouté',
            ) ==
            true,
      );
      bloc.add(
        const SettingsServiceSaved(
          SettingsService(name: 'Service fictif ajouté'),
        ),
      );
      final created = await updated.timeout(const Duration(seconds: 5));
      final service = created.data!.services.firstWhere(
        (u) => u.name == 'Service fictif ajouté',
      );
      expect(
        (await s.clinic.reader.careUnits()).any((u) => u.id == service.id),
        isTrue,
      );
      final changed = s.clinic.clinical.changes.firstWhere(
        (c) => c == ClinicalChange.access,
      );
      await s.source.saveService(
        SettingsService(
          id: service.id,
          name: 'Service fictif renommé',
          shortName: 'SFR',
        ),
      );
      await changed;
      final persisted = (await s.source.readSettingsData()).services.firstWhere(
        (u) => u.id == service.id,
      );
      expect(persisted.name, 'Service fictif renommé');
      expect(persisted.shortName, 'SFR');
    },
  );
}
