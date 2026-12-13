import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_template.dart';
import 'package:lopitalo/features/establishment/domain/entities/wizard_rights.dart';

/// Prépare ce que l'assistant affiche à partir de la saisie.
abstract final class RegistrationDraftBuilder {
  /// Étiquettes courtes des droits, dans l'ordre de [WizardRights.all].
  static const _rightTags = [
    'Patients',
    'Admissions',
    'Constantes',
    'Examens',
    'Résultats',
    'Personnel',
    'Paramètres',
  ];

  static RegistrationDraft build({
    required EstablishmentSetup setup,
    required RegistrationTemplate template,
    required String newService,
    required int selectedService,
    Session? session,
  }) {
    final chosen = {for (final s in setup.services) s.name.toLowerCase()};
    final roomServices = setup.services.where((s) => !s.technical).toList();
    final selected = setup.services.isEmpty
        ? 0
        : selectedService.clamp(0, setup.services.length - 1);
    final rooms = setup.services.isEmpty
        ? const <RoomSetup>[]
        : setup.services[selected].rooms;
    final nextLetter = String.fromCharCode(
      'A'.codeUnitAt(0) + rooms.length % 26,
    );
    final rights = [for (final r in WizardRights.all) r.label];
    final roles = [
      for (final role in setup.roles)
        RoleDraft(
          name: role.name,
          scope: role.scope,
          permissions: role.permissions,
          isSystem: role.isSystem,
          summary: _summary(role.permissions),
          rights: [
            for (var i = 0; i < rights.length; i++)
              WizardRights.granted(role.permissions, i),
          ],
        ),
    ];
    final bedCount = roomServices.fold<int>(
      0,
      (n, s) => n + s.rooms.fold<int>(0, (m, r) => m + r.beds.length),
    );
    return RegistrationDraft(
      name: setup.name,
      types: template.types,
      type: setup.type,
      country: setup.country,
      city: setup.city,
      timezone: setup.timezone,
      services: [for (final s in setup.services) s.name],
      newService: newService,
      suggestions: [
        for (final s in template.serviceSuggestions)
          if (!chosen.contains(s.name.toLowerCase())) s.name,
      ],
      organisation: [
        for (final s in setup.services)
          ServiceDraft(
            name: s.name,
            technical: s.technical,
            shortName: s.shortName,
            roomCount: s.rooms.length,
          ),
      ],
      selectedService: setup.services.isEmpty
          ? 0
          : selectedService.clamp(0, setup.services.length - 1),
      rooms: [
        for (final service in setup.services)
          for (final r in service.rooms)
            RoomDraft(
              name: r.name,
              service: service.name,
              prefix: r.prefix,
              beds: r.beds,
            ),
      ],
      selectedRooms: [
        for (final r in rooms)
          RoomDraft(
            name: r.name,
            service: setup.services[selected].name,
            prefix: r.prefix,
            beds: r.beds,
          ),
      ],
      newRoom: RoomDraft(
        name: 'Salle $nextLetter',
        prefix: nextLetter,
        beds: [for (var i = 1; i <= 4; i++) '$nextLetter$i'],
      ),
      roles: roles,
      rights: rights,
      matrix: roles,
      levels: [
        for (final level in setup.priorities)
          PriorityLevelDraft(
            label: level.name,
            tone: level.tone,
            alarm: '${level.unseenDelayMin ?? 0}',
          ),
      ],
      labReminder:
          'Rappel toutes les ${setup.labReminderMin} min tant que le '
          'résultat manque',
      labReminderDetail:
          'Pour les examens marqués urgents. Modifiable plus tard.',
      admin: AdminDraft(
        lastName: setup.owner.lastName,
        firstName: setup.owner.firstName,
        function: setup.owner.jobTitle,
        email: setup.owner.email,
      ),
      codeDigits: '',
      codeLength: 6,
      resendIn: '',
      summary: [
        ('Services', setup.services.length),
        ('Salles', roomServices.fold<int>(0, (n, s) => n + s.rooms.length)),
        ('Lits', bedCount),
        ('Rôles', setup.roles.length),
      ],
      session: session,
    );
  }

  static List<String> _summary(Set<String> permissions) {
    final granted = [
      for (var i = 0; i < WizardRights.all.length; i++)
        if (WizardRights.granted(permissions, i)) _rightTags[i],
    ];
    if (granted.length == WizardRights.all.length) return const ['Tout'];
    return granted.take(3).toList();
  }
}
