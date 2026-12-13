import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/search_patients.dart';

// Données fictives.
const _rows = [
  PatientRow(
    admissionId: 'a',
    bed: 'A1',
    name: 'Patient Exemple',
    priority: 'Standard',
    tone: PriorityTone.standard,
    diagnosis: 'Fracture du tibia',
    day: 'J+2',
    temperature: '37,0',
  ),
  PatientRow(
    admissionId: 'a',
    bed: 'B4',
    name: 'Héloïse Test',
    priority: 'Prioritaire',
    tone: PriorityTone.urgent,
    diagnosis: 'Appendicite opérée',
    day: 'J+1',
    temperature: '38,6',
  ),
];

Future<List<PatientRow>> _search(String query) async => (await SearchPatients()(
  SearchPatientsParams(patients: _rows, query: query),
)).getOrElse(() => []);

void main() {
  test('une recherche vide renvoie tous les patients', () async {
    expect(await _search('  '), _rows);
  });

  test('trouve par nom, sans majuscules ni accents', () async {
    expect(await _search('heloise'), [_rows[1]]);
  });

  test('trouve par lit et par diagnostic', () async {
    expect(await _search('a1'), [_rows[0]]);
    expect(await _search('appendicite'), [_rows[1]]);
  });

  test('ne trouve rien', () async {
    expect(await _search('zzz'), isEmpty);
  });
}
