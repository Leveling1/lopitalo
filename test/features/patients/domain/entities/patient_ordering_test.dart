import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

PatientRow patient(String name, int order) => PatientRow(
  admissionId: name,
  bed: '',
  name: name,
  priority: '',
  tone: PriorityTone.standard,
  diagnosis: '',
  day: '',
  temperature: '',
  priorityOrder: order,
);

void main() {
  test(
    'ordre configuré décroissant puis alphabet français sans tenir compte de la casse',
    () {
      final rows = [
        patient('Zulu fictif', 0),
        patient('Émile fictif', 0),
        patient('alpha fictif', 0),
        patient('Zulu prioritaire fictif', 8),
      ]..sort(PatientRow.compare);
      expect(rows.map((p) => p.name), [
        'Zulu prioritaire fictif',
        'alpha fictif',
        'Émile fictif',
        'Zulu fictif',
      ]);
    },
  );
}
