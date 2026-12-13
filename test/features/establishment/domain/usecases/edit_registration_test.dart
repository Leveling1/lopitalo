import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/usecases/edit_registration.dart';

void main() {
  final edit = EditRegistration();
  final empty = EstablishmentFixtures.data;
  test('commence sans identité ni organisation fictive', () {
    expect(empty.name, isEmpty);
    expect(empty.admin.email, isEmpty);
    expect(empty.services, isEmpty);
    expect(empty.rooms, isEmpty);
    expect(empty.roles, isEmpty);
    expect(empty.levels, isEmpty);
  });
  test('rattache les salles aux services et recalcule le résumé', () async {
    var draft = empty;
    for (final s in ['Service fictif A', 'Service fictif B']) {
      draft = (await edit(
        RegistrationEdit(draft, RegistrationField.addService, s),
      )).getOrElse(() => throw StateError('échec'));
    }
    draft = (await edit(
      RegistrationEdit(draft, RegistrationField.addRoom, {
        'name': 'Salle fictive',
        'prefix': 'F',
        'count': '3',
      }),
    )).getOrElse(() => throw StateError('échec'));
    expect(draft.selectedRooms.single.beds, ['F1', 'F2', 'F3']);
    expect(draft.organisation.first.roomCount, 1);
    expect(draft.summary, contains(('Lits', 3)));
    draft = (await edit(
      RegistrationEdit(draft, RegistrationField.selectService, 1),
    )).getOrElse(() => throw StateError('échec'));
    expect(draft.selectedRooms, isEmpty);
    draft = (await edit(
      RegistrationEdit(
        draft,
        RegistrationField.renameService,
        'Service renommé',
        index: 0,
      ),
    )).getOrElse(() => throw StateError('échec'));
    expect(draft.rooms.single.service, 'Service renommé');
  });
  test('refuse les doublons et les nombres de lits invalides', () async {
    final draft = empty.copyWith(services: ['Service fictif']);
    expect(
      (await edit(
        RegistrationEdit(
          draft,
          RegistrationField.addService,
          ' service FICTIF ',
        ),
      )).isLeft(),
      isTrue,
    );
    for (final count in ['0', '-1', 'abc', '501']) {
      expect(
        (await edit(
          RegistrationEdit(draft, RegistrationField.addRoom, {
            'name': 'Salle fictive',
            'prefix': 'F',
            'count': count,
          }),
        )).isLeft(),
        isTrue,
      );
    }
  });
  test(
    'conserve les droits choisis et la même liste sur les trois formats',
    () async {
      final rights = List.filled(empty.rights.length, false)..[2] = true;
      final draft = (await edit(
        RegistrationEdit(
          empty,
          RegistrationField.saveRole,
          RoleDraft(name: 'Rôle fictif', summary: const [], rights: rights),
        ),
      )).getOrElse(() => throw StateError('échec'));
      expect(draft.roles.single.summary, [empty.rights[2]]);
      expect(draft.matrix, draft.roles);
      expect(draft.roles.single.rights[2], isTrue);
    },
  );
}
