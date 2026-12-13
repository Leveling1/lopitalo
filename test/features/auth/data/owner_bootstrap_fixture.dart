import 'package:lopitalo/features/auth/data/models/owner_bootstrap.dart';

const fakeOwnerEmail = 'owner@example.invalid';
const fakeOwnerAuthId = '00000000-0000-0000-0000-000000000001';
const fakeOwnerId = '00000000-0000-0000-0000-000000000002';
const fakeEstablishmentId = '00000000-0000-0000-0000-000000000003';

Map<String, dynamic> fakeOwnerBootstrapJson() {
  Map<String, dynamic> row(String id) => {
    'id': id,
    'establishment_id': fakeEstablishmentId,
    'created_at': '2026-12-01T00:00:00Z',
    'updated_at': 'bootstrap:test',
    'device_id': null,
    'deleted_at': null,
  };
  return {
    'schema_version': 1,
    'establishment_id': fakeEstablishmentId,
    'account_id': fakeOwnerId,
    'tables': {
      for (final name in OwnerBootstrap.tableNames)
        name: <Map<String, dynamic>>[],
      'accounts': [
        {
          ...row(fakeOwnerId),
          'username': 'owner-$fakeOwnerAuthId',
          'last_name': 'Fictif',
          'first_name': 'Test',
          'email': fakeOwnerEmail,
          'auth_provider_id': fakeOwnerAuthId,
          'is_owner': true,
          'status': 'active',
          'activation_attempts': null,
        },
      ],
      'establishments': [
        {
          ...row(fakeEstablishmentId),
          'code': 'FICTIF',
          'name': 'Établissement fictif',
          'type': 'general',
          'timezone': 'Africa/Kinshasa',
          'status': 'active',
          'owner_account_id': fakeOwnerId,
        },
      ],
      'units': [
        {
          ...row('00000000-0000-0000-0000-000000000004'),
          'kind': 'care',
          'name': 'Service fictif',
          'short_name': 'Fictif',
          'sort_order': null,
        },
      ],
      'establishment_settings': [
        {
          ...row('00000000-0000-0000-0000-000000000005'),
          'key': 'registration',
          'value_json': {'name': 'Établissement fictif'},
        },
      ],
    },
  };
}
