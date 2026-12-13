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

  test('plan vide : salles et lits libres du service', () async {
    final plan = await ward.readPlan();
    expect(plan.rooms.first.name, 'Salle A');
    expect(bed(plan, 'A1').state, BedState.free);
    expect(plan.selected, isNull);
    expect(plan.newRoom.name, isNot('Salle A'));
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
}
