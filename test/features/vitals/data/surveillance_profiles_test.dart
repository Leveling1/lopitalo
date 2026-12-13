import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/database/services/surveillance_profile_store.dart';
import 'package:lopitalo/core/clinical/surveillance_profile.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import '../../../support/clinic_stack.dart';
import '../../patients/patients_test_stack.dart';

void main() {
  late ClinicStack s;
  late VitalsLocalDataSource source;
  setUp(() async {
    s = await ClinicStack.create();
    source = VitalsLocalDataSource(
      manager: s.t.manager,
      writer: s.t.writer,
      reader: s.reader,
      context: s.clinical,
      current: s.current,
    );
  });
  tearDown(() => s.dispose());

  for (final (name, expected) in [
    ('Chirurgie', SurveillanceProfile.surgery),
    ('Gynéco-obstétrique', SurveillanceProfile.surgery),
    ('Médecine interne', SurveillanceProfile.internalMedicine),
    ('Pédiatrie', SurveillanceProfile.pediatrics),
  ]) {
    test(
      '$name : champs attendus selon le séjour, même si un autre service est affiché',
      () async {
        await patientsSource(s).admit(fakeAdmission());
        final units = await s.reader.careUnits();
        final target = units.firstWhere((u) => u.name == name);
        await s.t.writer.update('admissions', s.clinical.admissionId!, {
          'unit_id': target.id,
        });
        s.clinical.unitId = units.last.id;
        final data = await source.readData();
        expect(data.inputs.map((f) => f.code), expected.vitalCodes);
        expect(data.inputs.first.pair, isTrue);
        expect(data.painEnabled, isFalse);
        if (name == 'Pédiatrie') {
          await source.record({
            'height': (71.5, null),
            'muac': (13, null),
            'head_circumference': (42, null),
          });
          final result = await source.readData();
          expect(result.series.firstWhere((p) => p.code == 'height').values, [
            71.5,
          ]);
          expect(
            result.history.single.values.map((v) => v.$1),
            containsAll(['71,5 cm', '13,0 cm', '42,0 cm']),
          );
        }
      },
    );
  }
  test(
    'profil configurable, indépendant du nom, sans doublon au rechargement',
    () async {
      final unit = (await s.reader.activeUnit())!;
      final db = s.t.manager.db;
      await s.t.writer.update('units', unit.id, {'name': 'Unité fictive'});
      final renamed = await (db.select(
        db.units,
      )..where((u) => u.id.equals(unit.id))).getSingle();
      final store = SurveillanceProfileStore(db, s.t.writer);
      expect(
        (await store.forUnit(renamed)).vitalCodes,
        SurveillanceProfile.surgery.vitalCodes,
      );
      final setting =
          await (db.select(
                db.establishmentSettings,
              )..where((v) => v.key.equals('clinical.surveillance.${unit.id}')))
              .getSingle();
      await s.t.writer.update('establishment_settings', setting.id, {
        'value_json': jsonEncode({
          'vital_codes': ['temp', 'weight'],
          'pediatric_admission': true,
        }),
      });
      expect((await store.forUnit(renamed)).vitalCodes, ['temp', 'weight']);
      expect((await patientsSource(s).readData()).admission.pediatric, isTrue);
      expect(
        await (db.select(
          db.establishmentSettings,
        )..where((v) => v.key.equals(setting.key))).get(),
        hasLength(1),
      );
    },
  );
  test(
    'transfert : anciens relevés conservés, paramètres archivés non réactivés',
    () async {
      await patientsSource(s).admit(fakeAdmission());
      final units = await s.reader.careUnits();
      final pediatric = units.firstWhere((u) => u.name == 'Pédiatrie');
      await s.t.writer.update('admissions', s.clinical.admissionId!, {
        'unit_id': pediatric.id,
      });
      await source.record({'height': (70, null)});
      await s.t.writer.update('admissions', s.clinical.admissionId!, {
        'unit_id': units.first.id,
      });
      var result = await source.readData();
      expect(result.inputs.map((p) => p.code), isNot(contains('height')));
      expect(result.series.firstWhere((p) => p.code == 'height').values, [70]);
      final db = s.t.manager.db;
      final p = await (db.select(
        db.vitalParameters,
      )..where((p) => p.code.equals('temp'))).getSingle();
      await s.t.writer.update('vital_parameters', p.id, {
        'archived_at': DateTime.utc(2026),
      });
      result = await source.readData();
      expect(result.inputs.map((p) => p.code), isNot(contains('temp')));
    },
  );
}
