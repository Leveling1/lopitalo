import 'package:lopitalo/core/access/permissions.dart';
import 'establishment_setup.dart';
import 'registration_draft.dart';
import 'wizard_rights.dart';

/// Adapte la saisie de l'assistant à la création locale de l'établissement.
abstract final class RegistrationSetupMapper {
  static EstablishmentSetup fromDraft(
    RegistrationDraft draft,
    EstablishmentSetup previous,
    String password,
  ) => previous.copyWith(
    name: draft.name,
    type: draft.type,
    country: draft.country,
    city: draft.city,
    timezone: draft.timezone,
    services: [
      for (final name in draft.services)
        ServiceSetup(
          name: name,
          shortName: name,
          technical: draft.organisation.any(
            (s) => s.name == name && s.technical,
          ),
          rooms: [
            for (final room in draft.rooms.where((r) => r.service == name))
              RoomSetup(name: room.name, prefix: room.prefix, beds: room.beds),
          ],
        ),
    ],
    roles: [
      for (final role in draft.roles)
        RoleSetup(
          name: role.name,
          scope: role.scope ?? RoleScopes.ownUnits,
          isSystem: role.isSystem,
          permissions: _permissions(role),
        ),
    ],
    priorities: [
      for (final level in draft.levels)
        PrioritySetup(
          name: level.label,
          tone: level.tone,
          unseenDelayMin: int.tryParse(level.alarm) == 0
              ? null
              : int.tryParse(level.alarm),
        ),
    ],
    owner: OwnerSetup(
      lastName: draft.admin.lastName,
      firstName: draft.admin.firstName,
      jobTitle: draft.admin.function,
      email: draft.admin.email,
      password: password,
    ),
  );

  static Set<String> _permissions(RoleDraft role) {
    final selected = {
      for (
        var i = 0;
        i < role.rights.length && i < WizardRights.all.length;
        i++
      )
        if (role.rights[i]) ...WizardRights.all[i].permissions,
    };
    final removed = {
      for (
        var i = 0;
        i < role.rights.length && i < WizardRights.all.length;
        i++
      )
        if (!role.rights[i] && WizardRights.granted(role.permissions, i))
          ...WizardRights.all[i].permissions,
    };
    return {
      ...role.permissions.where((p) => !removed.contains(p)),
      ...selected,
    };
  }
}
