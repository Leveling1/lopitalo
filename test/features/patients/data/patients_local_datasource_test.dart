import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';

import '../../../support/clinic_stack.dart';
import '../patients_test_stack.dart';

void main() {
  late ClinicStack s;
  late PatientsLocalDataSource source;

  setUp(() async {
    s = await ClinicStack.create();
    source = patientsSource(s);
  });
  tearDown(() async => s.dispose());

  test(
    'sortie facultative : aucune date automatique et date choisie conservée',
    () async {
      final withoutDate = await source.admit(fakeAdmission());
      expect(
        (await s.reader.stay(withoutDate)).admission.plannedDischargeAt,
        isNull,
      );
      final date = DateTime(2027, 1, 8);
      final withDate = await source.admit(
        fakeAdmission(plannedDischargeAt: date),
      );
      expect(
        (await s.reader.stay(withDate)).admission.plannedDischargeAt,
        date.toUtc(),
      );
    },
  );

  test('service vide : aucun patient, un lit proposé', () async {
    final data = await source.readData(null);
    expect(data.patients, isEmpty);
    expect(data.selected, isNull);
    expect(data.admission.bedId, isNotNull);
    expect(data.admission.bed, 'A1');
    expect(
      data.admission.fileNumber,
      matches(RegExp(r'^P-\w+-0001 · provisoire$')),
    );
    expect(data.admission.levels.map((l) => l.label), contains('Prioritaire'));
  });

  test("admet un patient : il occupe le lit, sa fiche s'ouvre", () async {
    final id = await source.admit(fakeAdmission());
    final data = await source.readData(id);
    expect(data.patients.single.bed, 'A1');
    expect(data.patients.single.name, 'Testeur Paul');
    expect(data.patients.single.day, 'J0');
    final file = data.selected!;
    expect(file.admissionId, id);
    expect(file.fileNumber, contains(' · provisoire'));
    await s.t.writer.update('patients', file.patientId, {
      'file_number': 'DOSSIER-FICTIF-001',
    });
    expect(
      (await source.readData(id)).selected!.fileNumber,
      'DOSSIER-FICTIF-001',
    );
    expect(file.priority, 'Prioritaire');
    expect(file.tone, PriorityTone.urgent);
    expect(file.tags.first, '34 ans · homme');
    expect(file.diagnosis, 'Douleur abdominale');
    expect(file.dischargeKinds, contains('Décédé'));
    // Le lit suivant est proposé pour la prochaine admission.
    expect(data.admission.bed, 'A2');
    expect(data.admission.fileNumber, endsWith('-0002 · provisoire'));
  });

  test(
    'un identifiant de service hors du périmètre ne retourne aucun séjour',
    () async {
      await source.admit(fakeAdmission());
      final data = await source.readData(
        null,
        PatientScope(unitId: 'inaccessible'),
      );
      expect(data.patients, isEmpty);
      expect(data.archives, isEmpty);
      expect(data.selected, isNull);
    },
  );

  test('plus de lit libre : admission refusée', () async {
    final data = await source.readData(null);
    final beds = data.admission.bed;
    expect(beds, isNotEmpty);
    // Remplit tous les lits du service.
    while ((await source.readData(null)).admission.bedId != null) {
      await source.admit(fakeAdmission());
    }
    await expectLater(
      source.admit(fakeAdmission()),
      throwsA(isA<PatientActionException>()),
    );
  });

  test('un ancien marquage « vu » ne réinitialise pas le délai', () async {
    final id = await source.admit(fakeAdmission());
    final later = patientsSource(
      s,
      now: DateTime.now().add(const Duration(hours: 3)),
    );
    var file = (await later.readData(id)).selected!;
    expect(file.unseen, isTrue);
    expect(file.alarmDetail, 'Alarme à 2 h');
    await later.markSeen(id);
    file = (await later.readData(id)).selected!;
    expect(file.unseen, isTrue);
  });

  test("l'ouverture du dossier est tracée une fois par période", () async {
    final id = await source.admit(fakeAdmission());
    final file = (await source.readData(id)).selected!;
    await source.openFile(id);
    await source.openFile(id);
    final db = s.t.manager.db;
    final logs = await db.select(db.recordAccessLogs).get();
    expect(logs, hasLength(1));
    expect(logs.single.context, 'file');
    expect(logs.single.signature, isNotEmpty);
    // La trace part aussi dans le journal de synchronisation.
    final ops = await db.select(db.ops).get();
    expect(
      ops.where((o) => o.targetTable == 'record_access_logs'),
      hasLength(1),
    );
    expect(s.clinical.patientId, file.patientId);
  });

  test(
    'la fiche archivée conserve la date de sortie et son identifiant',
    () async {
      final id = await source.admit(fakeAdmission());
      await source.discharge(id, 'Sorti');
      final archived = (await source.readData()).archives.single;
      expect(archived.admissionId, id);
      await source.openFile(archived.admissionId);
      final later = patientsSource(
        s,
        now: DateTime.now().add(const Duration(days: 8)),
      );
      final data = await later.readData();
      expect(data.patients, isEmpty);
      expect(data.selected!.admissionId, id);
      expect(data.selected!.archived, isTrue);
      expect(data.selected!.stay.todayLabel, startsWith('Sorti le '));
      expect(data.selected!.stay.days, 1);
      final outside = await later.readData(
        id,
        PatientScope(unitId: 'inaccessible'),
      );
      expect(outside.selected, isNull);
    },
  );

  test('sortie : le lit se libère, le séjour passe aux archives', () async {
    final id = await source.admit(fakeAdmission());
    await source.discharge(id, 'Sorti');
    final data = await source.readData(null);
    expect(data.patients, isEmpty);
    expect(data.admission.bed, 'A1');
    expect(data.archives.single.outcome, 'Sorti');
  });

  test('antécédents et allergies saisis à l’admission sont affichés', () async {
    final id = await source.admit(fakeAdmission(history: ' Allergie fictive '));
    final patient = (await source.readData(id)).selected!;
    expect(patient.medicalHistory, [('À savoir', 'Allergie fictive')]);
    await s.t.writer.insert('allergies', {
      'patient_id': patient.patientId,
      'substance': 'Produit fictif',
      'reaction': 'éruption',
    });
    expect((await source.readData(id)).selected!.medicalHistory.first, (
      'Allergie',
      'Produit fictif · éruption',
    ));
  });

  test(
    'antécédents ajoutés, corrigés puis retirés après l’admission',
    () async {
      final id = await source.admit(fakeAdmission());
      Future<PatientFile> file() async => (await source.readData(id)).selected!;
      Future<void> save(String text) async {
        final input = (await file()).editInput!;
        await source.updatePatient(
          PatientEditInput(
            admissionId: id,
            lastName: input.lastName,
            firstName: input.firstName,
            sex: input.sex,
            age: input.age,
            contactPhone: input.contactPhone,
            reason: input.reason,
            history: text,
          ),
        );
      }

      await save('Allergie fictive');
      await save('Allergie fictive corrigée');
      expect((await file()).medicalHistory, [
        ('À savoir', 'Allergie fictive corrigée'),
      ]);
      expect((await file()).editInput!.history, 'Allergie fictive corrigée');
      await save('');
      expect((await file()).medicalHistory, isEmpty);
    },
  );
}
