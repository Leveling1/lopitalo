import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/organization/bed_labels.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/entities/wizard_rights.dart';

/// Règles de modification de la saisie de l'assistant (en mémoire : rien
/// n'est écrit avant « Créer l'établissement »).
abstract final class EditSetup {
  static const shortNameMax = 14;

  /// Ajoute un service s'il n'existe pas déjà.
  static EstablishmentSetup addService(EstablishmentSetup s, String name) {
    final clean = name.trim();
    if (clean.isEmpty) return s;
    final exists = s.services.any(
      (x) => x.name.toLowerCase() == clean.toLowerCase(),
    );
    if (exists) return s;
    final short = clean.length > shortNameMax
        ? '${clean.substring(0, shortNameMax - 1)}.'
        : clean;
    return s.copyWith(
      services: [
        ...s.services,
        ServiceSetup(name: clean, shortName: short),
      ],
    );
  }

  static EstablishmentSetup removeService(EstablishmentSetup s, int index) {
    if (index < 0 || index >= s.services.length) return s;
    return s.copyWith(services: [...s.services]..removeAt(index));
  }

  /// Ajoute une salle et ses lits au [careIndex]-ième service de soins.
  static EstablishmentSetup addRoom(
    EstablishmentSetup s,
    int careIndex,
    String name,
    String prefix,
    int bedCount,
  ) {
    var care = -1;
    final services = [
      for (final service in s.services)
        if (!service.technical && ++care == careIndex)
          service.copyWith(
            rooms: [
              ...service.rooms,
              RoomSetup(
                name: name.trim(),
                prefix: prefix.trim(),
                beds: BedLabels.series(prefix, bedCount),
              ),
            ],
          )
        else
          service,
    ];
    return s.copyWith(services: services);
  }

  /// Coche ou décoche un droit. Le rôle administrateur garde toujours la
  /// gestion du personnel : sans lui, plus personne ne pourrait créer de
  /// comptes.
  static EstablishmentSetup toggleRight(
    EstablishmentSetup s,
    int roleIndex,
    int rightIndex,
    bool value,
  ) {
    if (roleIndex < 0 || roleIndex >= s.roles.length) return s;
    final role = s.roles[roleIndex];
    final keepsStaff = WizardRights.all[rightIndex].permissions.contains(
      Permissions.usersManage,
    );
    if (role.isSystem && keepsStaff && !value) return s;
    final permissions = WizardRights.toggle(
      role.permissions,
      rightIndex,
      value,
    );
    final roles = [...s.roles]
      ..[roleIndex] = role.copyWith(permissions: permissions);
    return s.copyWith(roles: roles);
  }

  /// Nouveau rôle limité à ses services, avec le droit de voir les patients.
  static EstablishmentSetup addRole(EstablishmentSetup s) {
    var n = s.roles.length + 1;
    while (s.roles.any((r) => r.name == 'Rôle $n')) {
      n++;
    }
    return s.copyWith(
      roles: [
        ...s.roles,
        RoleSetup(
          name: 'Rôle $n',
          scope: RoleScopes.ownUnits,
          permissions: WizardRights.all.first.permissions,
        ),
      ],
    );
  }
}
