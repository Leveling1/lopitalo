import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';

/// Paramètres fictifs, pour l'affichage hors ligne.
abstract final class SettingsFixtures {
  static const data = SettingsData(
    establishment: 'Hôpital Bonne Espérance',
    groups: [
      SettingGroup('Mon compte', [
        SettingEntry(SettingTopic.profile, 'Profil', 'Mbuyi Grâce'),
        SettingEntry(SettingTopic.pin, 'Code PIN', 'Modifier'),
        SettingEntry(SettingTopic.textSize, 'Taille du texte', 'Grande'),
      ]),
      SettingGroup('Établissement', meta: 'administrateurs', [
        SettingEntry(SettingTopic.info, 'Informations', 'Bonne Espérance'),
        SettingEntry(
          SettingTopic.structure,
          'Services, salles et lits',
          '4 services',
        ),
        SettingEntry(SettingTopic.roles, 'Rôles et permissions', '5 rôles'),
        SettingEntry(
          SettingTopic.priorities,
          'Priorités et alarmes',
          '3 niveaux',
        ),
        SettingEntry(SettingTopic.labExams, 'Examens du laboratoire', '38'),
      ]),
      SettingGroup('Cet appareil', [
        SettingEntry(SettingTopic.sync, 'Synchronisation', 'Auto'),
        SettingEntry(SettingTopic.history, 'Historique'),
        SettingEntry(SettingTopic.about, 'À propos', 'v 1.0.0'),
      ]),
    ],
    tabletGroups: [
      SettingGroup('Établissement', [
        SettingEntry(SettingTopic.info, 'Informations'),
        SettingEntry(SettingTopic.structure, 'Services, salles, lits'),
        SettingEntry(SettingTopic.roles, 'Rôles'),
        SettingEntry(SettingTopic.priorities, 'Priorités'),
        SettingEntry(SettingTopic.labExams, 'Examens'),
      ]),
      SettingGroup('Compte et appareil', [
        SettingEntry(SettingTopic.profile, 'Profil'),
        SettingEntry(SettingTopic.sync, 'Synchronisation'),
      ]),
    ],
    desktopGroups: [
      SettingGroup('Établissement', [
        SettingEntry(SettingTopic.info, 'Informations'),
        SettingEntry(SettingTopic.structure, 'Services, salles, lits'),
        SettingEntry(SettingTopic.roles, 'Rôles et permissions'),
        SettingEntry(SettingTopic.priorities, 'Priorités et alarmes'),
        SettingEntry(SettingTopic.labExams, 'Examens du labo'),
      ]),
      SettingGroup('Compte', [
        SettingEntry(SettingTopic.profile, 'Profil'),
        SettingEntry(SettingTopic.pin, 'Code PIN'),
        SettingEntry(SettingTopic.textSize, 'Affichage'),
      ]),
    ],
    levels: [
      AlarmLevel('Prioritaire', PriorityTone.urgent, '2 h'),
      AlarmLevel('À surveiller', PriorityTone.watch, '4 h'),
      AlarmLevel('Standard', PriorityTone.standard, 'Aucune'),
    ],
    levelsIntro:
        "Les niveaux affichés à l'admission et sur le plan des lits. Les "
        'couleurs rouge, jaune et gris sont fixes pour rester lisibles '
        'partout.',
    labReminder: '10 min',
    roleName: 'Infirmier·ère',
    roleAccounts: '24 comptes',
    permissions: [
      'Voir les patients',
      'Admettre et faire sortir',
      'Saisir des constantes',
      'Demander des examens',
      'Saisir des résultats',
      'Gérer le personnel',
    ],
    rolePermissions: [true, false, true, true, false, false],
    roles: ['Médecin', 'Infirmier·ère', 'Laborantin·e', 'Direction', 'Admin.'],
    matrix: [
      [true, true, true, true, true],
      [true, false, false, false, true],
      [true, true, false, false, false],
      [true, true, false, false, false],
      [false, false, true, false, false],
      [false, false, false, false, true],
    ],
    textSizes: ['Normale', 'Grande', 'Très grande'],
    textSize: 1,
    previewTitle: 'Mbala Kevin · A3',
    previewDetail: 'Non vu depuis 4 h 10. Température 38,6 °C.',
  );
}
