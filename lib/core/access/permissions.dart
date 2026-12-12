// Dart pur : partagé par le domaine de toutes les features.

/// Une permission du catalogue.
class PermissionDef {
  const PermissionDef(this.code, this.module, this.label);

  final String code;
  final String module;
  final String label;
}

/// Catalogue des permissions, fixé par le code (docs/architecture-modulaire.md
/// §2). Les rôles, eux, sont des données propres à chaque établissement.
abstract final class Permissions {
  static const patientRead = 'patient.read';
  static const patientAdmit = 'patient.admit';
  static const vitalsWrite = 'vitals.write';
  static const careWrite = 'care.write';
  static const notesWrite = 'notes.write';
  static const labRead = 'lab.read';
  static const labRequest = 'lab.request';
  static const labResultWrite = 'lab.result.write';
  static const alarmsManage = 'alarms.manage';
  static const auditRead = 'audit.read';
  static const auditAccessRead = 'audit.access.read';
  static const usersManage = 'users.manage';
  static const organizationManage = 'organization.manage';
  static const settingsManage = 'settings.manage';
  static const devicesManage = 'devices.manage';

  static const catalog = <PermissionDef>[
    PermissionDef(patientRead, 'patients', 'Voir les patients'),
    PermissionDef(patientAdmit, 'patients', 'Admettre, modifier, faire sortir'),
    PermissionDef(vitalsWrite, 'vitals', 'Saisir les constantes'),
    PermissionDef(careWrite, 'handover', 'Conduite à tenir, surveillance'),
    PermissionDef(notesWrite, 'handover', 'Écrire des transmissions'),
    PermissionDef(labRead, 'lab', 'Voir les examens'),
    PermissionDef(labRequest, 'lab', 'Demander un examen'),
    PermissionDef(labResultWrite, 'lab', 'Saisir un résultat'),
    PermissionDef(
      alarmsManage,
      'alerts',
      'Régler les alarmes, la sortie prévue',
    ),
    PermissionDef(auditRead, 'audit', "Voir l'historique des modifications"),
    PermissionDef(auditAccessRead, 'audit', 'Voir qui a ouvert un dossier'),
    PermissionDef(usersManage, 'access', 'Gérer le personnel'),
    PermissionDef(organizationManage, 'organization', 'Gérer salles et lits'),
    PermissionDef(settingsManage, 'settings', 'Paramètres'),
    PermissionDef(devicesManage, 'access', 'Gérer les appareils'),
  ];
}

/// Périmètre d'un rôle.
abstract final class RoleScopes {
  static const ownUnits = 'own_units';
  static const selectedUnits = 'selected_units';
  static const establishment = 'establishment';
}
