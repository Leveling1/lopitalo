import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/surveillance_profile.dart';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';

import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';

void main() {
  late ClinicStack s;
  late VitalsLocalDataSource source;

  setUp(() async {
    s = await ClinicStack.create();
    // Les tests du catalogue complet utilisent le profil de médecine interne.
    final unit = (await s.reader.activeUnit())!;
    final db = s.t.manager.db;
    final setting =
        await (db.select(db.establishmentSettings)
              ..where((x) => x.key.equals('clinical.surveillance.${unit.id}')))
            .getSingle();
    await s.t.writer.update('establishment_settings', setting.id, {
      'value_json': jsonEncode({
        'vital_codes': SurveillanceProfile.internalMedicine.vitalCodes,
      }),
    });
    source = VitalsLocalDataSource(
      manager: s.t.manager,
      writer: s.t.writer,
      reader: s.reader,
      context: s.clinical,
      current: s.current,
    );
  });
  tearDown(() async => s.dispose());

  test('patient sorti : aucun relevé', () async {
    final id = await patientsSource(s).admit(fakeAdmission());
    await patientsSource(s).discharge(id, 'Sorti');
    await expectLater(
      source.record({'temp': (37, null)}),
      throwsA(isA<DischargedPatientException>()),
    );
    final db = s.t.manager.db;
    expect(await db.select(db.vitalReadings).get(), isEmpty);
  });

  test(
    'correction : original conservé, lectures et courbes corrigées',
    () async {
      await patientsSource(s).admit(fakeAdmission());
      await source.record({
        'temp': (39, null),
        'bp': (120, 80),
        'pain': (3, null),
      });
      final db = s.t.manager.db;
      final original = await db.select(db.vitalReadings).getSingle();
      final originalValues = await db.select(db.vitalValues).get();
      final beforeSeen = await s.reader.lastSeen(original.patientId);
      await source.record({'temp': (37, null)}, readingId: original.id);
      var data = await source.readData();
      expect(data.readingCount, 1);
      expect(data.history.single.id, original.id);
      expect(
        data.history.single.details.map((v) => v.$1),
        contains('Température'),
      );
      expect(data.series.firstWhere((v) => v.code == 'temp').values, [37]);
      expect(data.lastPressure, '120/80 mmHg');
      expect(data.pain, 3);
      expect(
        data.inputs.firstWhere((v) => v.code == 'temp').placeholder,
        '37,0',
      );
      final latest = (await s.reader.latestReading(original.patientId))!;
      expect(latest.$1.id, original.id);
      expect(
        latest.$2.firstWhere((v) => v.parameter.code == 'temp').text,
        '37,0 °C',
      );
      expect(await s.reader.lastSeen(original.patientId), beforeSeen);
      expect(
        await (db.select(
          db.vitalReadings,
        )..where((r) => r.id.equals(original.id))).getSingle(),
        original,
      );
      expect(
        await (db.select(
          db.vitalValues,
        )..where((v) => v.readingId.equals(original.id))).get(),
        originalValues,
      );
      await source.record({'temp': (38, null)}, readingId: original.id);
      data = await source.readData();
      expect(data.readingCount, 1);
      expect(data.series.firstWhere((v) => v.code == 'temp').values, [38]);
      expect(
        data.inputs.firstWhere((v) => v.code == 'temp').placeholder,
        '38,0',
      );
      expect(await db.select(db.vitalReadings).get(), hasLength(3));
    },
  );

  test(
    'correction refusée pour un autre patient ou un séjour terminé',
    () async {
      final patients = patientsSource(s);
      final admission = await patients.admit(fakeAdmission());
      await source.record({'temp': (39, null)});
      final original = (await source.readData()).history.single;
      await patients.discharge(admission, 'Sortie');
      await expectLater(
        source.record({'temp': (37, null)}, readingId: original.id),
        throwsA(isA<NoOpenPatientException>()),
      );
      await patients.admit(fakeAdmission());
      await expectLater(
        source.record({'temp': (37, null)}, readingId: original.id),
        throwsA(isA<NoOpenPatientException>()),
      );
    },
  );

  test('aucun dossier ouvert : refus', () async {
    await expectLater(
      source.readData(),
      throwsA(isA<NoOpenPatientException>()),
    );
  });

  test('enregistre un relevé, le lit en courbe et en tableau', () async {
    final admission = await patientsSource(s).admit(fakeAdmission());
    expect(s.clinical.admissionId, admission);
    var data = await source.readData();
    expect(data.readingCount, 0);
    expect(data.inputs.first.code, 'bp');
    expect(data.inputs.map((f) => f.code), isNot(contains('pain')));
    expect(data.painEnabled, isFalse);

    final changes = <ClinicalChange>[];
    final sub = s.clinical.changes.listen(changes.add);
    await source.record({
      'temp': (38.6, null),
      'bp': (135, 85),
      'pulse': (96, null),
      'pain': (3, null),
    });
    await pumpEventQueue();
    await sub.cancel();
    expect(changes, contains(ClinicalChange.data));

    data = await source.readData();
    expect(data.readingCount, 1);
    expect(data.tableHeaders.first, '°C');
    final (_, cells) = data.tableRows.single;
    expect(cells.first, ('38,6', true));
    expect(data.lastPressure, '135/85 mmHg');
    expect(data.pain, 3);
    final temp = data.series.firstWhere((x) => x.code == 'temp');
    expect(temp.values, [38.6]);
    expect(temp.min, lessThanOrEqualTo(36));
    expect(data.history.single.author, isNotEmpty);
  });

  test(
    'indications : dernière valeur de chaque paramètre, même ancienne',
    () async {
      await patientsSource(s).admit(fakeAdmission());
      var now = DateTime.utc(2026, 1, 1);
      source = VitalsLocalDataSource(
        manager: s.t.manager,
        writer: s.t.writer,
        reader: s.reader,
        context: s.clinical,
        current: s.current,
        now: () => now,
      );
      expect(
        (await source.readData()).inputs.every((f) => f.placeholder == '—'),
        isTrue,
      );
      await source.record({
        'weight': (62.5, null),
        'bp': (120, 80),
        'temp': (37.2, null),
      });
      for (var i = 0; i < 41; i++) {
        now = now.add(const Duration(hours: 1));
        await source.record({'temp': (38.6, null)});
      }
      final data = await source.readData();
      final fields = {for (final field in data.inputs) field.code: field};
      expect(fields['weight']!.placeholder, '62,5');
      expect(fields['temp']!.placeholder, '38,6');
      expect(fields['bp']!.systolicPlaceholder, '120');
      expect(fields['bp']!.diastolicPlaceholder, '80');
      expect(fields['diuresis']!.placeholder, '—');
      expect(fields.values.every((f) => f.value.isEmpty), isTrue);

      await patientsSource(s).admit(fakeAdmission());
      expect(
        (await source.readData()).inputs.every((f) => f.placeholder == '—'),
        isTrue,
      );
    },
  );

  test('indications : ignore les relevés et les valeurs supprimés', () async {
    await patientsSource(s).admit(fakeAdmission());
    await source.record({'temp': (37.2, null)});
    final db = s.t.manager.db;
    final reading = await db.select(db.vitalReadings).getSingle();
    final value = await db.select(db.vitalValues).getSingle();
    // Simule une suppression reçue par synchronisation (tables en ajout seul).
    await (db.update(db.vitalValues)..where((v) => v.id.equals(value.id)))
        .write(VitalValuesCompanion(deletedAt: Value(DateTime.utc(2026))));
    expect(
      (await source.readData()).inputs
          .firstWhere((f) => f.code == 'temp')
          .placeholder,
      '—',
    );
    await (db.update(db.vitalValues)..where((v) => v.id.equals(value.id)))
        .write(const VitalValuesCompanion(deletedAt: Value(null)));
    await (db.update(db.vitalReadings)..where((r) => r.id.equals(reading.id)))
        .write(VitalReadingsCompanion(deletedAt: Value(DateTime.utc(2026))));
    expect(
      (await source.readData()).inputs
          .firstWhere((f) => f.code == 'temp')
          .placeholder,
      '—',
    );
  });

  test('glycémie, poids et diurèse : saisie, historique et courbes', () async {
    await patientsSource(s).admit(fakeAdmission());
    final inputs = (await source.readData()).inputs;
    expect(inputs.firstWhere((f) => f.code == 'glucose').unit, 'mg/dL');
    expect(inputs.firstWhere((f) => f.code == 'weight').unit, 'kg');
    expect(inputs.firstWhere((f) => f.code == 'diuresis').unit, 'mL/h');
    await source.record({
      'glucose': (110, null),
      'weight': (62.5, null),
      'diuresis': (50, null),
    });
    final data = await source.readData();
    for (final (code, value) in [
      ('glucose', 110.0),
      ('weight', 62.5),
      ('diuresis', 50.0),
    ]) {
      expect(data.series.firstWhere((s) => s.code == code).values, [value]);
    }
    expect(data.tableHeaders, containsAll(['Glyc.', 'Poids', 'Diurèse']));
    expect(
      data.history.single.values.map((v) => v.$1),
      containsAll(['110 mg/dL', '62,5 kg', '50 mL/h']),
    );
  });

  test(
    'ancien catalogue : ajout unique de la diurèse, archivage respecté',
    () async {
      await patientsSource(s).admit(fakeAdmission());
      final db = s.t.manager.db;
      await (db.delete(
        db.vitalParameters,
      )..where((p) => p.code.equals('diuresis'))).go();
      await source.readData();
      await source.readData();
      final parameter = await (db.select(
        db.vitalParameters,
      )..where((p) => p.code.equals('diuresis'))).getSingle();
      expect(parameter.unit, 'mL/h');
      await s.t.writer.update('vital_parameters', parameter.id, {
        'archived_at': DateTime.utc(2026, 1, 1),
      });
      expect(
        (await source.readData()).inputs.map((f) => f.code),
        isNot(contains('diuresis')),
      );
      expect(
        await (db.select(
          db.vitalParameters,
        )..where((p) => p.code.equals('diuresis'))).get(),
        hasLength(1),
      );
    },
  );

  test(
    'ancien catalogue : les paramètres mesurés restent consultables',
    () async {
      await patientsSource(s).admit(fakeAdmission());
      final db = s.t.manager.db;
      await (db.update(db.vitalParameters)
            ..where((p) => p.code.isIn(['weight', 'glucose'])))
          .write(const VitalParametersCompanion(showChart: Value(false)));
      await source.record({'weight': (62.5, null), 'glucose': (110, null)});
      final data = await source.readData();
      expect(
        data.series.map((s) => s.code),
        containsAll(['weight', 'glucose']),
      );
    },
  );
}
