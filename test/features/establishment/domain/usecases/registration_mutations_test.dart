import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/usecases/edit_registration.dart';

void main() {
  final edit = EditRegistration();
  Future<RegistrationDraft> change(
    RegistrationDraft d,
    RegistrationField field,
    Object value, {
    int? index,
  }) async => (await edit(
    RegistrationEdit(d, field, value, index: index),
  )).getOrElse(() => throw StateError('Mutation refusée'));
  test(
    'localisation liée et fuseau automatique, avec les deux zones de RDC',
    () async {
      var d = EstablishmentFixtures.data;
      expect(d.city, 'Kinshasa');
      expect(d.timezone, 'Africa/Kinshasa');
      d = await change(d, RegistrationField.city, 'Lubumbashi');
      expect(d.timezone, 'Africa/Lubumbashi');
      d = await change(d, RegistrationField.country, 'Rwanda');
      expect(d.city, isEmpty);
      expect(d.timezone, isEmpty);
      expect(d.cityOptions, contains('Kigali'));
      expect(d.cityOptions, isNot(contains('Kinshasa')));
      expect(
        (await edit(
          RegistrationEdit(d, RegistrationField.city, 'Kinshasa'),
        )).isLeft(),
        isTrue,
      );
      d = await change(d, RegistrationField.city, 'Kigali');
      expect(d.timezone, 'Africa/Kigali');
    },
  );
  test(
    'suppression en cascade et conservation du service sélectionné',
    () async {
      var d = EstablishmentFixtures.data;
      for (final name in ['A', 'B', 'C']) {
        d = await change(d, RegistrationField.addService, name);
      }
      d = await change(d, RegistrationField.addRoom, {
        'name': 'Salle fictive',
        'prefix': 'F',
        'count': '2',
      });
      d = await change(d, RegistrationField.selectService, 2);
      d = await change(d, RegistrationField.removeService, '', index: 0);
      expect(d.services[d.selectedService], 'C');
      expect(d.rooms, isEmpty);
      expect(d.summary, contains(('Lits', 0)));
      d = await change(d, RegistrationField.removeService, '', index: 1);
      d = await change(d, RegistrationField.removeService, '', index: 0);
      expect(d.services, isEmpty);
      expect(d.selectedRooms, isEmpty);
      expect(d.selectedService, 0);
    },
  );
  test(
    'modifie une salle et ses lits, refuse les doublons, recalcule les totaux',
    () async {
      var d = EstablishmentFixtures.data.copyWith(services: ['Service fictif']);
      d = await change(d, RegistrationField.addRoom, {
        'name': 'Salle A',
        'prefix': 'A',
        'count': '2',
      });
      d = await change(d, RegistrationField.addRoom, {
        'name': 'Salle B',
        'prefix': 'B',
        'count': '2',
      });
      d = await change(d, RegistrationField.saveBed, {
        'original': 'A1',
        'name': 'Lit personnalisé',
      }, index: 0);
      d = await change(d, RegistrationField.addRoom, {
        'name': 'Salle renommée',
        'prefix': 'A',
        'count': '2',
      }, index: 0);
      expect(d.rooms.first.beds.first, 'Lit personnalisé');
      expect(
        (await edit(
          RegistrationEdit(d, RegistrationField.saveBed, {
            'original': 'A2',
            'name': 'B1',
          }, index: 0),
        )).isLeft(),
        isTrue,
      );
      d = await change(d, RegistrationField.removeBed, {
        'original': 'A2',
      }, index: 0);
      expect(d.summary, contains(('Lits', 3)));
      d = await change(d, RegistrationField.addRoom, {
        'name': 'Salle renommée',
        'prefix': 'C',
        'count': '3',
      }, index: 0);
      expect(d.rooms.first.beds, ['C1', 'C2', 'C3']);
      d = await change(d, RegistrationField.removeRoom, '', index: 0);
      expect(d.rooms.single.name, 'Salle B');
      expect(d.summary, contains(('Lits', 2)));
    },
  );
  test('supprime les rôles et les priorités ajoutés', () async {
    var d = EstablishmentFixtures.data;
    d = await change(
      d,
      RegistrationField.saveRole,
      RoleDraft(
        name: 'Rôle fictif',
        summary: const [],
        rights: List.filled(d.rights.length, false),
      ),
    );
    d = await change(
      d,
      RegistrationField.saveLevel,
      const PriorityLevelDraft(
        label: 'Niveau fictif',
        tone: PriorityTone.standard,
        alarm: '0',
      ),
    );
    d = await change(d, RegistrationField.removeRole, '', index: 0);
    d = await change(d, RegistrationField.removeLevel, '', index: 0);
    expect(d.roles, isEmpty);
    expect(d.matrix, isEmpty);
    expect(d.levels, isEmpty);
    expect(d.summary, contains(('Rôles', 0)));
    expect(
      (await edit(
        RegistrationEdit(d, RegistrationField.removeRole, '', index: 0),
      )).isLeft(),
      isTrue,
    );
  });
}
