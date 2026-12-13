import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import '../../../domain/entities/pediatric_admission.dart';

/// Champs structurés réutilisant le catalogue et les valeurs personnalisables.
class PediatricAdmissionStore {
  const PediatricAdmissionStore(this.db, this.writer);
  final AppDatabase db;
  final LocalWriter writer;

  Future<void> save(
    String patientId,
    UnitRow unit,
    PediatricAdmission input,
  ) async {
    for (final entry in input.values.entries) {
      if (entry.value.trim().isEmpty) continue;
      final key = 'pediatric.${entry.key}';
      var field =
          await (db.select(db.customFields)..where(
                (f) =>
                    f.unitId.equals(unit.id) &
                    f.key.equals(key) &
                    f.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      final id =
          field?.id ??
          const Uuid().v5(
            Namespace.url.value,
            '${unit.establishmentId}/${unit.id}/$key',
          );
      if (field == null) {
        await writer.insert('custom_fields', {
          'unit_id': unit.id,
          'target': 'patient',
          'key': key,
          'label': PediatricAdmission.labels[entry.key],
          'field_type': ['gestational_age', 'birth_weight'].contains(entry.key)
              ? 'number'
              : 'text',
          'sort_order': PediatricAdmission.labels.keys.toList().indexOf(
            entry.key,
          ),
        }, id: id);
      }
      await writer.insert('custom_field_values', {
        'field_id': id,
        'target_id': patientId,
        'value': entry.value.trim(),
      });
    }
  }

  Future<List<(String, String)>> details(PatientRow patient) async {
    final fields =
        await (db.select(db.customFields)
              ..where((f) => f.deletedAt.isNull() & f.key.like('pediatric.%'))
              ..orderBy([(f) => OrderingTerm.asc(f.sortOrder)]))
            .get();
    final values =
        await (db.select(db.customFieldValues)..where(
              (v) => v.deletedAt.isNull() & v.targetId.equals(patient.id),
            ))
            .get();
    return [
      if (patient.birthDate != null && !patient.birthDateEstimated)
        ('Date de naissance', ClinicalFormat.date(patient.birthDate!)),
      if (patient.contactName?.isNotEmpty == true)
        ('Parent / accompagnant', patient.contactName!),
      if (patient.contactPhone?.isNotEmpty == true)
        ('Téléphone de l’accompagnant', patient.contactPhone!),
      for (final field in fields)
        for (final value in values)
          if (value.fieldId == field.id && value.value?.isNotEmpty == true)
            (field.label, value.value!),
    ];
  }
}
