import 'package:lopitalo/core/access/current_account.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_local_datasource.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';

import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';
import '../ward_test_stack.dart';

void main() {
  late ClinicStack s;
  late WardLocalDataSource ward;

  setUp(() async {
    s = await ClinicStack.create();
    ward = wardSource(s);
  });
  tearDown(() async => s.dispose());

  WardBed bed(WardPlan plan, String label) =>
      plan.rooms.expand((r) => r.beds).firstWhere((b) => b.bed == label);

  test(
    'numéros triés naturellement et choix conservé dans le même service',
    () async {
      final unit = await s.reader.activeUnit();
      final room = await s.t.writer.insert('rooms', {
        'unit_id': unit!.id,
        'name': 'Salle fictive tri',
        'sort_order': 99,
      });
      for (final label in ['12', '2', '9', '1', '10']) {
        await s.t.writer.insert('beds', {
          'room_id': room,
          'label': label,
          'status': 'in_service',
        });
      }
      var plan = await ward.readPlan();
      final sorted = plan.rooms.firstWhere((r) => r.id == room).beds;
      expect(sorted.map((b) => b.bed), ['1', '2', '9', '10', '12']);
      await ward.selectBed(sorted[1]);
      await ward.selectService(unit.id);
      plan = await ward.readPlan();
      expect(plan.transferToId, sorted[1].bedId);
      expect(
        (await patientsSource(s).readData()).admission.bedId,
        sorted[1].bedId,
      );
    },
  );

  test('plan vide : salles et lits libres du service', () async {
    final plan = await ward.readPlan();
    expect(plan.rooms.first.name, 'Salle A');
    expect(plan.services.first.freeCount, plan.freeCount);
    expect(bed(plan, 'A1').state, BedState.free);
    expect(plan.selected, isNull);
    expect(plan.newRoom.name, isNot('Salle A'));
  });

  test(
    'services : lits libres, choix par identifiant et actions existantes',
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
      final bedId = await s.t.writer.insert('beds', {
        'room_id': roomId,
        'label': 'X1',
        'status': 'in_service',
      });
      var plan = await ward.readPlan();
      expect(plan.services.firstWhere((u) => u.id == unitId).freeCount, 1);
      s.clinical.bedId = plan.rooms.first.beds.first.bedId;
      await ward.selectService(unitId);
      expect(s.clinical.unitId, unitId);
      expect(s.clinical.bedId, isNull);
      plan = await ward.readPlan();
      expect(plan.service, 'Service fictif');
      expect(plan.rooms.single.beds.single.bedId, bedId);
      await ward.setBedAvailable(bedId, false);
      plan = await ward.readPlan();
      expect(plan.services.firstWhere((u) => u.id == unitId).freeCount, 0);
      expect(plan.rooms.single.beds.single.state, BedState.unavailable);
      await ward.setBedAvailable(bedId, true);
      expect((await ward.readPlan()).freeCount, 1);
    },
  );

  test('services non autorisés ou inconnus : absents et refusés', () async {
    final units = await s.reader.careUnits();
    final me = s.current.value;
    s.current.value = CurrentAccount(
      accountId: me.accountId,
      establishmentId: me.establishmentId,
      permissions: me.permissions,
      wholeEstablishment: false,
      unitIds: {units.first.id},
    );
    final plan = await ward.readPlan();
    expect(plan.services.map((s) => s.id), [units.first.id]);
    await expectLater(
      ward.selectService('absent'),
      throwsA(isA<WardActionException>()),
    );
    if (units.length > 1) {
      await expectLater(
        ward.selectService(units.last.id),
        throwsA(isA<WardActionException>()),
      );
    }
  });

  test('un lit occupé est exclu des disponibilités du service', () async {
    final before = await ward.readPlan();
    await patientsSource(s).admit(fakeAdmission());
    final after = await ward.readPlan();
    expect(after.services.first.freeCount, before.services.first.freeCount - 1);
    expect(after.services.first.freeCount, after.freeCount);
  });

  test('lit libre choisi : proposé à la prochaine admission', () async {
    var plan = await ward.readPlan();
    await ward.selectBed(bed(plan, 'A2'));
    await patientsSource(s).admit(fakeAdmission());
    plan = await ward.readPlan();
    expect(bed(plan, 'A2').state, BedState.occupied);
    expect(bed(plan, 'A1').state, BedState.free);
    expect(plan.selected!.bed, 'A2');
    expect(plan.details[bed(plan, 'A2').bedId]!.lastReading, 'Aucun relevé');
  });

  test('changer de lit, puis lit indisponible et remis en service', () async {
    await patientsSource(s).admit(fakeAdmission());
    var plan = await ward.readPlan();
    expect(plan.transferFrom, 'A1');
    await ward.changeBed(bed(plan, 'A2').bedId, 'Isolement');
    plan = await ward.readPlan();
    expect(bed(plan, 'A2').state, BedState.occupied);
    expect(bed(plan, 'A1').state, BedState.free);

    await ward.setBedAvailable(bed(plan, 'A1').bedId, false);
    plan = await ward.readPlan();
    expect(bed(plan, 'A1').state, BedState.unavailable);
    await ward.setBedAvailable(bed(plan, 'A1').bedId, true);
    plan = await ward.readPlan();
    expect(bed(plan, 'A1').state, BedState.free);
  });

  test('un patient sorti ne change plus de lit', () async {
    final source = patientsSource(s);
    final id = await source.admit(fakeAdmission());
    await source.discharge(id, 'Sorti');
    final plan = await ward.readPlan();
    expect(plan.transferPatient, isEmpty);
    await expectLater(
      ward.changeBed(bed(plan, 'A2').bedId, 'Autre'),
      throwsA(isA<WardActionException>()),
    );
  });

  test('changer vers un lit occupé : refusé', () async {
    final source = patientsSource(s);
    await source.admit(fakeAdmission());
    await source.admit(fakeAdmission(firstName: 'Jean'));
    final plan = await ward.readPlan();
    await expectLater(
      ward.changeBed(bed(plan, 'A1').bedId, 'Autre'),
      throwsA(isA<WardActionException>()),
    );
  });

  test('ajoute une salle et ses lits', () async {
    await ward.addRoom('Salle Z', ['Z1', 'Z2']);
    final plan = await ward.readPlan();
    expect(plan.rooms.last.name, 'Salle Z');
    expect(plan.rooms.last.summary, '2 lits · Z1 à Z2');
  });
  test(
    'modification : identité et occupation conservées, retrait occupé refusé',
    () async {
      var room = (await ward.readPlan()).rooms.first;
      final firstId = room.beds.first.bedId;
      final lastId = room.beds.last.bedId;
      s.clinical.bedId = lastId;
      await patientsSource(s).admit(fakeAdmission());
      final before = await ward.readPlan();
      await expectLater(
        ward.updateRoom(room.id, 'Salle Z', 'Z', ['Z1']),
        throwsA(isA<WardActionException>()),
      );
      expect((await ward.readPlan()).rooms, before.rooms);
      await ward.updateRoom(room.id, 'Salle Z', 'Z', [
        for (var i = 1; i <= room.beds.length + 1; i++) 'Z$i',
      ]);
      room = (await ward.readPlan()).rooms.first;
      expect(room.beds.first.bedId, firstId);
      expect(
        room.beds.firstWhere((b) => b.bedId == lastId).state,
        BedState.occupied,
      );
      await expectLater(
        ward.deleteRoom(room.id),
        throwsA(isA<WardActionException>()),
      );
    },
  );

  test(
    'suppression logique des lits : historique et journal conservés',
    () async {
      final room = (await ward.readPlan()).rooms.first;
      s.clinical.bedId = room.beds.last.bedId;
      await ward.deleteRoom(room.id);
      expect(
        (await ward.readPlan()).rooms.any((r) => r.id == room.id),
        isFalse,
      );
      expect(s.clinical.bedId, isNull);
      final stored = await s.t.manager.db.select(s.t.manager.db.rooms).get();
      expect(stored.firstWhere((r) => r.id == room.id).deletedAt, isNotNull);
      final beds = await s.t.manager.db.select(s.t.manager.db.beds).get();
      expect(
        beds
            .where((b) => b.roomId == room.id)
            .every((b) => b.deletedAt != null),
        isTrue,
      );
      final ops = await s.t.manager.db.select(s.t.manager.db.ops).get();
      expect(
        ops.any((o) => o.rowId == room.id && o.action == 'delete'),
        isTrue,
      );
    },
  );

  test(
    'salle hors du service affiché : modification et suppression refusées',
    () async {
      final room = (await ward.readPlan()).rooms.first;
      final other = await s.t.writer.insert('units', {
        'name': 'Autre service fictif',
        'kind': 'care',
      });
      await ward.selectService(other);
      await expectLater(
        ward.updateRoom(room.id, 'Salle Z', 'Z', ['Z1']),
        throwsA(isA<WardActionException>()),
      );
      await expectLater(
        ward.deleteRoom(room.id),
        throwsA(isA<WardActionException>()),
      );
    },
  );
}
