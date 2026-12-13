import 'owner_bootstrap_fixture.dart';

/// Dossiers entièrement fictifs ; aucune donnée extraite d'un hôpital.
Map<String, dynamic> fakeClinicalBootstrapJson() {
  final json = fakeOwnerBootstrapJson();
  final tables = json['tables'] as Map<String, dynamic>;
  Map<String, dynamic> row(String id) => {
    'id': id,
    'establishment_id': fakeEstablishmentId,
    'created_at': '2026-12-01T00:00:00Z',
    'updated_at': 'bootstrap:test',
    'device_id': null,
    'deleted_at': null,
  };
  (tables['accounts'] as List).add({
    ...Map<String, dynamic>.from((tables['accounts'] as List).single as Map),
    'id': 'staff-fictif',
    'first_name': null,
    'is_owner': false,
    'auth_provider_id': null,
    'email': null,
    'username': 'FICTIF-personnel',
    'password_hash': 'secret distant fictif',
    'activation_code_hash': 'code distant fictif',
  });
  tables['patients'] = [
    {
      ...row('patient-fictif'),
      'provisional_number': 'IMP-FICTIF',
      'last_name': 'Patient fictif',
      'first_name': null,
      'status': 'active',
    },
  ];
  tables['admission_statuses'] = [
    {
      ...row('statut-fictif'),
      'label': 'Hospitalisé',
      'base_state': 'active',
      'sort_order': 0,
    },
  ];
  tables['admissions'] = [
    {
      ...row('sejour-fictif'),
      'patient_id': 'patient-fictif',
      'unit_id': '00000000-0000-0000-0000-000000000004',
      'status_id': 'statut-fictif',
      'admitted_at': '2026-12-01T00:00:00Z',
      'planned_discharge_at': '2026-12-13T00:00:00+01:00',
      'discharged_at': null,
    },
  ];
  tables['diagnoses'] = [
    {
      ...row('diagnostic-fictif'),
      'patient_id': 'patient-fictif',
      'admission_id': 'sejour-fictif',
      'label': 'Motif fictif à vérifier',
      'certainty': null,
    },
  ];
  tables['clinical_notes'] = [
    {
      ...row('note-fictive'),
      'patient_id': 'patient-fictif',
      'admission_id': 'sejour-fictif',
      'unit_id': '00000000-0000-0000-0000-000000000004',
      'kind': 'observation',
      'content': 'Observation entièrement fictive',
      'written_at': '2026-12-01T00:00:00Z',
    },
  ];
  return json;
}
