import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/filter_staff.dart';

StaffMember member(
  String id, {
  String name = 'Élodie Exemple',
  String status = 'active',
  List<String> roles = const ['Rôle exemple'],
  List<String> services = const ['Service exemple'],
}) => StaffMember(
  id: id,
  username: 'test-$id',
  accountStatus: status,
  initials: 'EE',
  name: name,
  role: roles.join(', '),
  service: services.join(', '),
  roleNames: roles,
  serviceNames: services,
  status: status,
  tone: StatusTone.active,
  line: '',
);

void main() {
  final staff = [
    member('1'),
    member(
      '2',
      name: 'Bob Fictif',
      status: 'pending',
      roles: ['Autre rôle'],
      services: ['Autre service'],
    ),
    member('3', status: 'disabled', services: []),
  ];
  Future<List<StaffMember>> search({
    String query = '',
    StaffStatusFilter status = StaffStatusFilter.all,
    String role = '',
    String service = '',
  }) async => (await FilterStaff()(
    FilterStaffParams(
      staff: staff,
      query: query,
      status: status,
      role: role,
      service: service,
    ),
  )).getOrElse(() => []);

  test('nom, identifiant, rôle et service sans casse ni accents', () async {
    expect(await search(query: ' ELODIE '), [staff[0], staff[2]]);
    expect(await search(query: 'test-2'), [staff[1]]);
    expect(await search(query: 'autre role'), [staff[1]]);
    expect(await search(query: 'autre service'), [staff[1]]);
    expect(await search(query: 'absent'), isEmpty);
  });
  test('combine statut, rôle, service et recherche', () async {
    expect(await search(status: StaffStatusFilter.pending), [staff[1]]);
    expect(await search(status: StaffStatusFilter.disabled), [staff[2]]);
    expect(
      await search(
        query: 'bob',
        role: 'Autre rôle',
        service: 'Autre service',
        status: StaffStatusFilter.pending,
      ),
      [staff[1]],
    );
    expect(
      await search(role: 'Rôle exemple', status: StaffStatusFilter.pending),
      isEmpty,
    );
    expect(await search(), staff);
  });
  test('les comptes couvrant tous les services restent visibles', () async {
    expect(await search(service: 'Autre service'), [staff[1], staff[2]]);
  });
  test(
    'un libellé contenant une virgule reste une seule affectation',
    () async {
      final item = member(
        '4',
        roles: ['Rôle, spécial'],
        services: ['Service, spécial'],
      );
      final result = await FilterStaff()(
        FilterStaffParams(
          staff: [item],
          role: 'Rôle, spécial',
          service: 'Service, spécial',
        ),
      );
      expect(result.getOrElse(() => []), [item]);
    },
  );
}
