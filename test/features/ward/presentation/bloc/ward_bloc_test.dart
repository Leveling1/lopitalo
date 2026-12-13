import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/features/ward/data/repositories/ward_repository_impl.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/usecases/ward_usecases.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';

import '../../../../support/clinic_stack.dart';
import '../../../patients/patients_test_stack.dart';
import '../../ward_test_stack.dart';

void main() {
  late ClinicStack s;
  late WardBloc bloc;

  setUp(() async {
    s = await ClinicStack.create();
    final r = WardRepositoryImpl(wardSource(s));
    bloc = WardBloc(
      getWardPlan: GetWardPlan(r, s.current),
      selectService: SelectWardService(r, s.current),
      selectBed: SelectWardBed(r, s.current),
      markSeen: MarkBedSeen(r, s.current),
      changeBed: ChangeBed(r, s.current),
      setAvailable: SetBedAvailable(r, s.current),
      addRoom: AddWardRoom(r, s.current),
      watch: WatchClinicalChanges(s.clinical),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<WardState> next(bool Function(WardState) test) =>
      bloc.stream.firstWhere(test);

  test("une admission ailleurs met le plan à jour", () async {
    bloc.add(const WardRequested());
    await next((x) => x.status == LoadStatus.success);
    await patientsSource(s).admit(fakeAdmission());
    final updated = await next(
      (x) => x.status == LoadStatus.success && x.data!.patientCount == 1,
    );
    final a1 = updated.data!.rooms.first.beds.first;
    expect(a1.state, BedState.occupied);
    expect(a1.patient, 'Testeur Paul');
  });

  test(
    'service choisi : le plan est chargé avant de signaler la navigation',
    () async {
      final unitId = await s.t.writer.insert('units', {
        'name': 'Service fictif',
        'kind': 'care',
        'sort_order': 99,
      });
      final roomId = await s.t.writer.insert('rooms', {
        'unit_id': unitId,
        'name': 'Salle fictive',
      });
      await s.t.writer.insert('beds', {
        'room_id': roomId,
        'label': 'X1',
        'status': 'in_service',
      });
      bloc.add(WardServiceSelected(unitId));
      final selected = await next((s) => s.serviceStatus == LoadStatus.success);
      expect(selected.data!.service, 'Service fictif');
      expect(selected.data!.rooms.single.beds.single.bed, 'X1');
      expect(selected.data!.freeCount, 1);
      bloc.add(
        WardBedAvailabilityToggled(selected.data!.rooms.single.beds.single),
      );
      final changed = await next((s) => s.actionStatus == LoadStatus.success);
      expect(changed.data!.freeCount, 0);
      bloc.add(const WardServiceSelected('absent'));
      await next((s) => s.serviceStatus == LoadStatus.failure);
      expect(bloc.state.data!.service, 'Service fictif');
    },
  );

  test('un lit occupé ne peut pas être mis hors service', () async {
    await patientsSource(s).admit(fakeAdmission());
    bloc.add(const WardRequested());
    final loaded = await next(
      (x) => x.status == LoadStatus.success && x.data!.patientCount == 1,
    );
    bloc.add(WardBedAvailabilityToggled(loaded.data!.rooms.first.beds.first));
    final failed = await next((x) => x.actionStatus == LoadStatus.failure);
    expect(failed.actionFailure!.message, contains('occupé'));
  });
}
