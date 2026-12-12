import 'package:lopitalo/core/access/permissions.dart';

/// Une case de la grille des droits de l'assistant, et les permissions
/// qu'elle donne.
class WizardRight {
  const WizardRight(this.label, this.permissions);

  final String label;
  final Set<String> permissions;
}

/// Les droits proposés dans l'assistant d'inscription.
abstract final class WizardRights {
  static const all = <WizardRight>[
    WizardRight('Voir les patients', {
      Permissions.patientRead,
      Permissions.labRead,
    }),
    WizardRight('Admettre, faire sortir', {
      Permissions.patientAdmit,
      Permissions.careWrite,
      Permissions.alarmsManage,
    }),
    WizardRight('Saisir les constantes', {
      Permissions.vitalsWrite,
      Permissions.notesWrite,
    }),
    WizardRight('Demander un examen', {Permissions.labRequest}),
    WizardRight('Saisir un résultat', {
      Permissions.labRead,
      Permissions.labResultWrite,
    }),
    WizardRight('Gérer le personnel', {
      Permissions.usersManage,
      Permissions.devicesManage,
      Permissions.auditRead,
      Permissions.auditAccessRead,
    }),
    WizardRight('Paramètres', {
      Permissions.settingsManage,
      Permissions.organizationManage,
    }),
  ];

  /// Le rôle a-t-il toutes les permissions de la case [index] ?
  static bool granted(Set<String> permissions, int index) =>
      permissions.containsAll(all[index].permissions);

  /// Coche ou décoche la case [index].
  static Set<String> toggle(Set<String> permissions, int index, bool value) {
    final codes = all[index].permissions;
    if (value) return {...permissions, ...codes};
    // On ne retire que ce qu'aucune autre case cochée ne donne.
    final kept = <String>{
      for (var i = 0; i < all.length; i++)
        if (i != index && granted(permissions, i)) ...all[i].permissions,
    };
    return permissions
        .where((p) => !codes.contains(p) || kept.contains(p))
        .toSet();
  }
}
