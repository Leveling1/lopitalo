import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/data/models/registration_codec.dart';
import 'package:lopitalo/features/establishment/domain/usecases/edit_registration.dart';

void main() {
  test('reprend un brouillon RDC sans ville avec Kinshasa et son fuseau', () {
    final data = RegistrationCodec.encode(
      EstablishmentFixtures.data.copyWith(city: '', timezone: ''),
    );
    final draft = RegistrationCodec.decode(data);
    expect(draft.city, 'Kinshasa');
    expect(draft.timezone, 'Africa/Kinshasa');
  });

  test(
    'restaure le brouillon et les relations après sérialisation, sans secret',
    () async {
      var draft = EstablishmentFixtures.data;
      final edit = EditRegistration();
      for (final (field, value) in [
        (RegistrationField.name, 'Établissement fictif'),
        (RegistrationField.addService, 'Service fictif'),
        (
          RegistrationField.addRoom,
          {'name': 'Salle fictive', 'prefix': 'F', 'count': '2'},
        ),
      ]) {
        draft = (await edit(
          RegistrationEdit(draft, field, value),
        )).getOrElse(() => throw StateError('échec'));
      }
      final raw = jsonEncode(RegistrationCodec.encode(draft));
      final restored = RegistrationCodec.decode(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      expect(restored.name, draft.name);
      expect(restored.rooms, draft.rooms);
      expect(restored.selectedRooms.single.beds, ['F1', 'F2']);
      expect(raw, isNot(contains('password')));
    },
  );
}
