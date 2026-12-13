import 'package:lopitalo/core/enums/enums.dart';
import '../../domain/entities/registration_draft.dart';
import '../../domain/entities/registration_location.dart';
import '../data_sources/local_datasource/establishment_fixtures.dart';

/// Format local et charge utile du point d'amorçage, sans mot de passe.
abstract final class RegistrationCodec {
  static Map<String, dynamic> encode(RegistrationDraft d) => {
    'name': d.name,
    'type': d.type,
    'country': d.country,
    'city': d.city,
    'timezone': d.timezone,
    'services': d.services,
    'technical_services': [
      for (final s in d.organisation)
        if (s.technical) s.name,
    ],
    'new_service': d.newService,
    'selected_service': d.selectedService,
    'rooms': [
      for (final r in d.rooms)
        {
          'name': r.name,
          'prefix': r.prefix,
          'beds': r.beds,
          'service': r.service,
        },
    ],
    'roles': [
      for (final r in d.roles)
        {
          'name': r.name,
          'rights': r.rights,
          'scope': r.scope,
          'permissions': r.permissions.toList(),
          'is_system': r.isSystem,
        },
    ],
    'levels': [
      for (final l in d.levels)
        {'name': l.label, 'tone': l.tone.name, 'delay': l.alarm},
    ],
    'admin': {
      'last_name': d.admin.lastName,
      'first_name': d.admin.firstName,
      'function': d.admin.function,
      'email': d.admin.email,
    },
  };
  static RegistrationDraft decode(Map<String, dynamic> j) {
    final empty = EstablishmentFixtures.data;
    final services = List<String>.from(j['services'] as List);
    final rooms = [
      for (final r in j['rooms'] as List)
        RoomDraft(
          name: r['name'] as String,
          prefix: r['prefix'] as String,
          beds: List<String>.from(r['beds'] as List),
          service: r['service'] as String,
        ),
    ];
    final roles = [
      for (final r in j['roles'] as List)
        RoleDraft(
          name: r['name'] as String,
          scope: r['scope'] as String?,
          permissions: Set<String>.from(r['permissions'] as List? ?? []),
          isSystem: r['is_system'] == true,
          summary: [
            for (var i = 0; i < empty.rights.length; i++)
              if ((r['rights'] as List)[i] == true) empty.rights[i],
          ],
          rights: List<bool>.from(r['rights'] as List),
        ),
    ];
    final a = j['admin'] as Map<String, dynamic>;
    final country = (j['country'] as String).isEmpty
        ? RegistrationLocation.defaultCountry
        : j['country'] as String;
    final city =
        country == RegistrationLocation.defaultCountry &&
            (j['city'] as String).trim().isEmpty
        ? RegistrationLocation.defaultCity
        : j['city'] as String;
    return empty.copyWith(
      name: j['name'] as String,
      type: j['type'] as String,
      country: country,
      city: city,
      timezone: RegistrationLocation.timezone(country, city) ?? '',
      newService: j['new_service'] as String? ?? '',
      services: services,
      selectedService: j['selected_service'] as int,
      rooms: rooms,
      roles: roles,
      organisation: [
        for (final s in services)
          ServiceDraft(
            name: s,
            shortName: s,
            technical: (j['technical_services'] as List? ?? []).contains(s),
            roomCount: rooms.where((r) => r.service == s).length,
          ),
      ],
      levels: [
        for (final l in j['levels'] as List)
          PriorityLevelDraft(
            label: l['name'] as String,
            tone: PriorityTone.values.byName(l['tone'] as String),
            alarm: l['delay'] as String,
          ),
      ],
      admin: AdminDraft(
        lastName: a['last_name'] as String,
        firstName: a['first_name'] as String,
        function: a['function'] as String,
        email: a['email'] as String,
      ),
      summary: [
        ('Services', services.length),
        ('Salles', rooms.length),
        ('Lits', rooms.fold(0, (n, r) => n + r.beds.length)),
        ('Rôles', roles.length),
      ],
    );
  }
}
