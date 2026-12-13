import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/domain/entities/pediatric_admission.dart';
import '../../../support/clinic_stack.dart';
import '../patients_test_stack.dart';

void main() {
  test(
    'admission pédiatrique : date exacte, accompagnant et données structurées hors ligne',
    () async {
      final s = await ClinicStack.create();
      addTearDown(s.dispose);
      final source = patientsSource(s);
      final db = s.t.manager.db;
      final unit = (await s.reader.careUnits()).firstWhere(
        (u) => u.name == 'Pédiatrie',
      );
      s.clinical.unitId = unit.id;
      final room = await s.t.writer.insert('rooms', {
        'unit_id': unit.id,
        'name': 'Salle fictive',
      });
      await s.t.writer.insert('beds', {'room_id': room, 'label': 'TEST'});
      expect((await source.readData()).admission.pediatric, isTrue);
      final birth = DateTime(2026, 12, 1);
      final admission = await source.admit(
        fakeAdmission(
          age: '',
          sex: -1,
          birthDate: birth,
          pediatric: const PediatricAdmission(
            contactName: 'Parent fictif',
            gestationalAge: '38',
            birthWeight: '3,2',
            feeding: 'Allaitement fictif',
            vaccination: 'À vérifier',
            nutrition: 'Observation fictive',
          ),
        ),
      );
      final patient = await (db.select(
        db.patients,
      )..where((p) => p.id.equals(s.clinical.patientId!))).getSingle();
      expect(patient.birthDate, DateTime.utc(2026, 12, 1));
      expect(patient.birthDateEstimated, isFalse);
      expect(patient.sex, isNull);
      expect(patient.contactName, 'Parent fictif');
      final fields = await db.select(db.customFields).get();
      expect(fields, hasLength(5));
      expect(
        fields.every((f) => f.unitId == unit.id && f.target == 'patient'),
        isTrue,
      );
      final values = await db.select(db.customFieldValues).get();
      expect(values, hasLength(5));
      expect(values.every((v) => v.targetId == patient.id), isTrue);
      final file = (await source.readData(admission)).selected!;
      expect(
        file.admissionDetails,
        containsAll([
          ('Date de naissance', '01/12/2026'),
          ('Parent / accompagnant', 'Parent fictif'),
          ('Poids de naissance (kg)', '3,2'),
          ('Statut vaccinal', 'À vérifier'),
        ]),
      );
      expect(file.editInput!.allowUnknownSex, isTrue);
      final edited = await UpdatePatient(
        PatientsRepositoryImpl(source),
        s.current,
      )(file.editInput!);
      expect(edited.isRight(), isTrue);
      final preserved = await (db.select(
        db.patients,
      )..where((p) => p.id.equals(patient.id))).getSingle();
      expect(preserved.birthDate, patient.birthDate);
      expect(preserved.sex, isNull);
      // La relecture n'ajoute ni champ ni valeur.
      await source.readData(admission);
      expect(await db.select(db.customFields).get(), hasLength(5));
      expect(await db.select(db.customFieldValues).get(), hasLength(5));
      // Le journal de synchronisation contient aussi les nouvelles valeurs.
      final operations = await db
          .customSelect(
            "SELECT COUNT(*) AS n FROM ops WHERE table_name = 'custom_field_values'",
          )
          .getSingle();
      expect(operations.read<int>('n'), 5);
    },
  );
}
