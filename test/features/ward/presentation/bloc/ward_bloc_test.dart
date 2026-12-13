import 'package:lopitalo/features/ward/domain/usecases/manage_ward_rooms.dart';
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
      updateRoom: UpdateWardRoom(r, s.current),
      deleteRoom: DeleteWardRoom(r, s.current),
      watch: WatchClinicalChanges(s.clinical),
    );
  });
  tearDown(() async {
    await bloc.close();
    await s.dispose();
  });

  Future<WardState> next(bool Function(WardState) test) =>
      bloc.stream.firstWhere(test);

  test(
    'le lit choisi est identifié même si deux salles ont le même numéro',
    () async {
      final unit = await s.reader.activeUnit();
      final ids = <String>[];
      for (final name in ['Salle fictive 1', 'Salle fictive 2']) {
        final roomId = await s.t.writer.insert('rooms', {
          'unit_id': unit!.id,
          'name': name,
        });
        ids.add(
          await s.t.writer.insert('beds', {
            'room_id': roomId,
            'label': '1',
            'status': 'in_service',
          }),
        );
      }
      bloc.add(const WardRequested());
      await next((s) => s.status == LoadStatus.success);
      bloc.add(WardTransferSelectionChanged(bedId: ids.last));
      final selected = await next((s) => s.transferBedId == ids.last);
      expect(selected.selectedTransferBed!.bedId, ids.last);
      bloc.add(WardBedChanged('1', 0, bedId: ids.last, forAdmission: true));
      await next((s) => s.actionStatus == LoadStatus.success);
      expect(s.clinical.bedId, ids.last);
      expect((await patientsSource(s).readData()).admission.bedId, ids.last);
    },
  );

  test('recherche un service et conserve la requête au rechargement', () async {
    bloc.add(const WardRequested());
    final loaded = await next(
      (s) => s.status == LoadStatus.success && s.visibleServices.isNotEmpty,
    );
    final name = loaded.visibleServices.first.name;
    bloc.add(WardServicesSearchChanged(name.toUpperCase()));
    final found = await next((s) => s.serviceQuery == name.toUpperCase());
    expect(found.visibleServices.first.name, name);
    bloc.add(const WardServicesSearchChanged('introuvable'));
    await next(
      (s) => s.serviceQuery == 'introuvable' && s.visibleServices.isEmpty,
    );
    bloc.add(const WardRequested());
    final reloaded = await next((s) => s.status == LoadStatus.success);
    expect(reloaded.visibleServices, isEmpty);
    bloc.add(const WardServicesSearchChanged(''));
    final all = await next(
      (s) => s.serviceQuery.isEmpty && s.visibleServices.isNotEmpty,
    );
    expect(all.visibleServices, all.data!.services);
  });

  test(
    'le filtre lits libres est conservé après rechargement et peut être retiré',
    () async {
      bloc.add(const WardRequested());
      await next(
        (x) => x.status == LoadStatus.success && x.visibleServices.isNotEmpty,
      );
      bloc.add(const WardAvailabilityFilterChanged(true));
      final free = await next(
        (x) => x.onlyFree && x.visibleServices.every((s) => s.freeCount > 0),
      );
      expect(free.visibleServices.every((s) => s.freeCount > 0), isTrue);
      bloc.add(const WardRequested());
      final again = await next((x) => x.status == LoadStatus.success);
      expect(again.onlyFree, isTrue);
      bloc.add(const WardAvailabilityFilterChanged(false));
      final all = await next(
        (x) =>
            !x.onlyFree && x.visibleServices.length == x.data!.services.length,
      );
      expect(all.visibleServices, all.data!.services);
    },
  );

  for (final existing in [false, true]) {
    test('choix avant admission, dossier déjà ouvert : $existing', () async {
      if (existing) await patientsSource(s).admit(fakeAdmission());
      final previousAdmission = s.clinical.admissionId;
      bloc.add(const WardRequested());
      final loaded = await next((x) => x.status == LoadStatus.success);
      final bed = loaded.data!.transferBeds.last;
      bloc.add(WardBedChanged(bed.bed, 0, forAdmission: true));
      await next((x) => x.actionStatus == LoadStatus.success);
      expect(s.clinical.bedId, bed.bedId);
      expect(s.clinical.admissionId, previousAdmission);
      final source = patientsSource(s);
      expect((await source.readData(null)).admission.bedId, bed.bedId);
      final id = await source.admit(fakeAdmission());
      expect((await source.readData(id)).selected!.bed, bed.bed);
    });
  }

  test('le filtre choisi est conservé quand le plan est relu', () async {
    bloc.add(const WardRequested());
    final loaded = await next((x) => x.status == LoadStatus.success);
    final allBeds = loaded.data!.filters.first.$3;
    expect(loaded.bedFilter, WardBedFilter.all);
    expect(loaded.visibleRooms, loaded.data!.rooms);
    expect(allBeds, greaterThan(0));

    bloc.add(const WardBedFilterChanged(WardBedFilter.free));
    final free = await next((x) => x.bedFilter == WardBedFilter.free);
    final freeBeds = [for (final r in free.visibleRooms) ...r.beds];
    expect(freeBeds, isNotEmpty);
    expect(freeBeds.every((b) => b.state == BedState.free), isTrue);
    expect(freeBeds.length, free.data!.freeCount);

    await patientsSource(s).admit(fakeAdmission());
    final reloaded = await next(
      (x) => x.status == LoadStatus.success && x.data!.patientCount == 1,
    );
    expect(reloaded.bedFilter, WardBedFilter.free);
    final stillFree = [for (final r in reloaded.visibleRooms) ...r.beds];
    expect(stillFree.length, freeBeds.length - 1);
    expect(stillFree.every((b) => b.state == BedState.free), isTrue);

    bloc.add(const WardBedFilterChanged(WardBedFilter.priority));
    final none = await next((x) => x.bedFilter == WardBedFilter.priority);
    final priorityBeds = [for (final r in none.visibleRooms) ...r.beds];
    expect(
      priorityBeds.every(
        (b) => b.state == BedState.occupied && b.tone == PriorityTone.urgent,
      ),
      isTrue,
    );
  });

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
  test(
    'modification et suppression : plan actualisé et erreur affichable',
    () async {
      bloc.add(const WardRequested());
      final loaded = await next((s) => s.status == LoadStatus.success);
      final room = loaded.data!.rooms.first;
      bloc.add(WardRoomUpdated(EditWardRoomParams(room.id, 'Salle Z', 'Z', 2)));
      final updated = await next((s) => s.actionStatus == LoadStatus.success);
      expect(updated.data!.rooms.first.name, 'Salle Z');
      bloc.add(WardRoomUpdated(EditWardRoomParams(room.id, '', 'Z', 2)));
      final failed = await next((s) => s.actionStatus == LoadStatus.failure);
      expect(failed.actionFailure!.message, contains('nom'));
      bloc.add(WardRoomDeleted(room.id));
      final deleted = await next((s) => s.actionStatus == LoadStatus.success);
      expect(deleted.actionFailure, isNull);
      expect(deleted.data!.rooms.any((r) => r.id == room.id), isFalse);
    },
  );
}
