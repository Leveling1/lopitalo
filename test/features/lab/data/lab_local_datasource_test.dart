import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/vital_flags.dart';
import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_local_datasource.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';

import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';
import '../lab_test_stack.dart';

void main() {
  late ClinicStack s;
  late LabLocalDataSource lab;
  var now = DateTime(2027, 1, 14, 10);

  setUp(() async {
    s = await ClinicStack.create();
    now = DateTime(2027, 1, 14, 10);
    lab = labSource(s, now: () => now);
    await patientsSource(s).admit(fakeAdmission());
  });
  tearDown(() async => s.dispose());

  String typeId(LabData d, String name) =>
      d.catalog.firstWhere((c) => c.name == name).id;

  test('catalogue de l’établissement, file vide', () async {
    final data = await lab.readData();
    expect(data.catalog.map((c) => c.name), contains('Glycémie'));
    expect(data.queue(LabQueueFilter.all), isEmpty);
    expect(data.entry, isNull);
    expect(data.patient, startsWith('Testeur Paul'));
    expect(data.reminder, 'Aucun rappel en attente');
  });

  test('sélection périmée : ne saisit jamais une autre demande', () async {
    final catalog = (await lab.readData()).catalog;
    await lab.requestExams([catalog.first.id], true);
    expect((await lab.readData()).entry, isNotNull);
    s.clinical.openExamRequest('demande-disparue');
    expect((await lab.readData()).entry, isNull);
    expect((await lab.readData('demande-disparue')).entry, isNull);
    final request = (await lab.readData()).queue(LabQueueFilter.all).single;
    expect((await lab.readData(request.id)).entry!.requestId, request.id);
  });

  test('demande urgente : en tête de file, rappel, suivi du patient', () async {
    var data = await lab.readData();
    await lab.requestExams([typeId(data, 'Créatinine')], false);
    now = now.add(const Duration(minutes: 5));
    await lab.requestExams([typeId(data, 'Numération formule sanguine')], true);
    now = now.add(const Duration(minutes: 3));
    data = await lab.readData();
    final all = data.queue(LabQueueFilter.all);
    expect(all.map((r) => r.exam), [
      'Numération formule sanguine',
      'Créatinine',
    ]);
    expect(all.first.urgent, isTrue);
    expect(all.first.wait, '3 min');
    expect(data.queue(LabQueueFilter.urgent), hasLength(1));
    expect(data.queue(LabQueueFilter.toReceive), hasLength(2));
    expect(data.reminder, startsWith('Prochain rappel dans'));
    expect(data.tracks, hasLength(2));
    expect(data.tracks.first.steps.first.$2, isTrue);
    expect(data.entry!.exam, 'Numération formule sanguine');
    expect(data.entry!.params.first.name, 'Hémoglobine');
  });

  test('reçu, puis résultat : la demande sort de la file', () async {
    var data = await lab.readData();
    await lab.requestExams([typeId(data, 'Glycémie')], true);
    data = await lab.readData();
    final request = data.entry!;
    await lab.receive(request.requestId);
    data = await lab.readData();
    expect(data.queue(LabQueueFilter.inProgress), hasLength(1));
    expect(data.queue(LabQueueFilter.all).first.step, startsWith('Reçu à'));
    expect(data.reminder, 'Aucun rappel en attente');

    await lab.recordResult(request.requestId, {
      request.params.first.id: (number: 180, text: null, flag: VitalFlag.high),
    }, 'À jeun');
    data = await lab.readData();
    expect(data.queue(LabQueueFilter.all), isEmpty);
    expect(data.result!.exam, 'Glycémie');
    expect(data.result!.flags, [('Glycémie 180', 'élevé')]);
    expect(data.result!.alarm, '1 valeur hors norme');
    expect(data.result!.params.single.history, [180]);
    await expectLater(
      lab.receive(request.requestId),
      throwsA(isA<LabActionException>()),
    );
  });

  test('examen libre : adressé au service qui saisit les résultats', () async {
    final db = s.t.manager.db;
    Future<String?> performing(String name) async {
      await lab.requestExams(const [], false, examNames: [name]);
      final type = (await db.select(db.examTypes).get()).firstWhere(
        (t) => t.name == name,
      );
      return (await db.select(db.examRequests).get())
          .lastWhere((r) => r.examTypeId == type.id)
          .performingUnitId;
    }

    // Personne ne peut encore répondre : la demande reste sans service.
    expect(await performing('Examen fictif A'), isNull);

    final units = await db.select(db.units).get();
    final laboratory = units.last.id;
    final role = await s.t.writer.insert('roles', {
      'name': 'Technicien fictif',
      'scope': 'own_units',
    });
    await s.t.writer.insert('role_permissions', {
      'role_id': role,
      'permission_code': 'lab.result.write',
    });
    final account = await s.t.writer.insert('accounts', {
      'username': 'TESTEUR TECHNICIEN',
      'last_name': 'Testeur',
      'first_name': 'Technicien',
      'status': 'active',
    });
    await s.t.writer.insert('account_roles', {
      'account_id': account,
      'role_id': role,
    });
    await s.t.writer.insert('account_units', {
      'account_id': account,
      'unit_id': laboratory,
    });
    expect(await performing('Examen fictif B'), laboratory);

    // Deux services peuvent répondre : ne pas choisir à leur place.
    await s.t.writer.insert('account_units', {
      'account_id': account,
      'unit_id': units.first.id,
    });
    expect(await performing('Examen fictif C'), isNull);
  });

  test('« Écho » et « écho » : un seul examen', () async {
    await lab.requestExams(const [], false, examNames: ['Écho fictive']);
    await lab.requestExams(const [], false, examNames: ['écho FICTIVE']);
    final db = s.t.manager.db;
    final types = await db.select(db.examTypes).get();
    expect(
      types.where((t) => t.name.toLowerCase() == 'écho fictive'),
      hasLength(1),
    );
  });

  test('patient sorti : demande refusée', () async {
    await patientsSource(s).discharge(s.clinical.admissionId!, 'Sorti');
    await expectLater(
      lab.requestExams(const [], false, examNames: ['Examen fictif']),
      throwsA(isA<LabActionException>()),
    );
  });

  test('sans dossier ouvert : demande refusée', () async {
    final data = await lab.readData();
    s.clinical.clear();
    await expectLater(
      lab.requestExams([typeId(data, 'Glycémie')], false),
      throwsA(isA<LabActionException>()),
    );
  });
}
