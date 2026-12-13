import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_template.dart';

/// Modèle « hôpital général » (`modele-hgr-4-services`).
///
/// Ce sont des **valeurs de départ**, toutes modifiables dans l'assistant puis
/// dans les paramètres. Rien ici n'est imposé par le code.
abstract final class GeneralHospitalTemplate {
  static const code = 'modele-hgr-4-services';

  static const _p = Permissions.catalog;

  static final template = RegistrationTemplate(
    code: code,
    types: const ['Hôpital', 'Clinique', 'Centre de santé', 'Autre'],
    serviceSuggestions: const [
      ServiceSetup(name: 'Urgences', shortName: 'Urgences'),
      ServiceSetup(name: 'Réanimation', shortName: 'Réa'),
      ServiceSetup(name: 'Maternité', shortName: 'Maternité'),
      ServiceSetup(name: 'Radiologie', shortName: 'Radio', technical: true),
    ],
    initial: EstablishmentSetup(
      name: '',
      type: 'Hôpital',
      country: 'RDC',
      city: '',
      timezone: 'Africa/Kinshasa',
      services: const [
        ServiceSetup(name: 'Chirurgie', shortName: 'Chirurgie'),
        ServiceSetup(name: 'Médecine interne', shortName: 'Médecine int.'),
        ServiceSetup(name: 'Pédiatrie', shortName: 'Pédiatrie'),
        ServiceSetup(name: 'Gynéco-obstétrique', shortName: 'Gynéco-obst.'),
        ServiceSetup(name: 'Laboratoire', shortName: 'Labo', technical: true),
      ],
      roles: [
        RoleSetup(
          name: 'Administrateur',
          scope: RoleScopes.establishment,
          permissions: {for (final p in _p) p.code},
          isSystem: true,
        ),
        const RoleSetup(
          name: 'Médecin',
          scope: RoleScopes.ownUnits,
          permissions: {
            Permissions.patientRead,
            Permissions.patientAdmit,
            Permissions.vitalsWrite,
            Permissions.careWrite,
            Permissions.notesWrite,
            Permissions.labRead,
            Permissions.labRequest,
            Permissions.alarmsManage,
            Permissions.auditRead,
          },
        ),
        const RoleSetup(
          name: 'Infirmier',
          scope: RoleScopes.ownUnits,
          permissions: {
            Permissions.patientRead,
            Permissions.vitalsWrite,
            Permissions.notesWrite,
            Permissions.labRead,
          },
        ),
        const RoleSetup(
          name: 'Laborantin',
          scope: RoleScopes.ownUnits,
          permissions: {Permissions.labRead, Permissions.labResultWrite},
        ),
        const RoleSetup(
          name: 'Direction',
          scope: RoleScopes.establishment,
          permissions: {
            Permissions.patientRead,
            Permissions.labRead,
            Permissions.usersManage,
            Permissions.devicesManage,
            Permissions.auditRead,
            Permissions.auditAccessRead,
          },
        ),
      ],
      priorities: const [
        PrioritySetup(name: 'Standard', tone: PriorityTone.standard),
        PrioritySetup(
          name: 'À surveiller',
          tone: PriorityTone.watch,
          unseenDelayMin: 240,
        ),
        PrioritySetup(
          name: 'Prioritaire',
          tone: PriorityTone.urgent,
          unseenDelayMin: 120,
        ),
      ],
      labReminderMin: 10,
      owner: const OwnerSetup(
        lastName: '',
        firstName: '',
        jobTitle: 'Médecin directeur',
        email: '',
        password: '',
      ),
    ),
  );
}

/// Catalogues cliniques de départ, créés avec l'établissement.
abstract final class ClinicalDefaults {
  /// (code, nom, abrégé, unité, type, décimales, normale basse, haute,
  /// courbe sur la feuille de surveillance). Dans l'ordre de la feuille.
  static const vitals =
      <(String, String, String, String?, String, int, double?, double?, bool)>[
        ('temp', 'Température', '°C', '°C', 'number', 1, 36, 37.5, true),
        ('pulse', 'Pouls', 'Pouls', '/min', 'number', 0, 60, 100, true),
        ('bp', 'Tension', 'TA', 'mmHg', 'pair', 0, 100, 140, true),
        ('spo2', 'SpO₂', 'SpO₂', '%', 'number', 0, 95, 100, true),
        ('resp', 'Fréq. resp.', 'FR', '/min', 'number', 0, 12, 20, true),
        ('glucose', 'Glycémie', 'Glyc.', 'mg/dL', 'number', 0, 70, 140, true),
        ('pain', 'Douleur', 'EVA', '/10', 'scale', 0, 0, 3, false),
        ('weight', 'Poids', 'Poids', 'kg', 'number', 1, null, null, true),
        ('height', 'Taille', 'Taille', 'cm', 'number', 1, null, null, true),
        (
          'muac',
          'Périmètre brachial',
          'PB',
          'cm',
          'number',
          1,
          null,
          null,
          true,
        ),
        (
          'head_circumference',
          'Périmètre crânien',
          'PC',
          'cm',
          'number',
          1,
          null,
          null,
          true,
        ),
        (
          'diuresis',
          'Diurèse',
          'Diurèse',
          'mL/h',
          'number',
          0,
          null,
          null,
          true,
        ),
      ];

  /// (nom, code, type de résultat, paramètres : (nom, unité, basse, haute)).
  static const exams =
      <(String, String, String, List<(String, String?, double?, double?)>)>[
        (
          'Numération formule sanguine',
          'NFS',
          'panel',
          [
            ('Hémoglobine', 'g/dL', 12, 17),
            ('Globules blancs', '/mm³', 4000, 10000),
            ('Plaquettes', '/mm³', 150000, 400000),
          ],
        ),
        ('Glycémie', 'GLY', 'numeric', [('Glycémie', 'mg/dL', 70, 140)]),
        ('Goutte épaisse', 'GE', 'choice', [('Résultat', null, null, null)]),
        ('Créatinine', 'CREA', 'numeric', [('Créatinine', 'mg/dL', 0.6, 1.2)]),
        ('Groupe sanguin', 'GS', 'choice', [('Groupe', null, null, null)]),
      ];

  /// (libellé, état de base).
  static const admissionStatuses = <(String, String)>[
    ('Hospitalisé', 'active'),
    ('Sorti', 'ended'),
    ('Transféré', 'ended'),
    ('Décédé', 'ended'),
    ('Sorti contre avis médical', 'ended'),
  ];

  static const visitTypes = ['Consultation', 'Urgence', 'Contrôle'];

  /// (type d'alerte, délai, répétition, destinataire).
  static const alertRules = <(String, int?, int?, String)>[
    ('unseen', null, null, 'responsible'),
    ('discharge_overdue', null, null, 'responsible'),
    ('urgent_exam', null, null, 'unit_team'),
    ('result_available', null, null, 'responsible'),
  ];

  /// Heures de début des gardes (de jour, de nuit), réglables.
  static const careSettings = <String, Object>{
    'care.day_shift_start_hour': 6,
    'care.night_shift_start_hour': 18,
  };

  /// Réglages de sécurité (docs/securite.md §12).
  static const securitySettings = <String, Object>{
    'security.lock_after_min': 5,
    'security.max_password_errors': 5,
    'security.max_days_without_sync': 30,
    'security.local_retention_days': 180,
    'security.activation_code_days': 7,
    'security.access_log_merge_min': 30,
  };

  static const modules = [
    'patients',
    'vitals',
    'lab',
    'alerts',
    'handover',
    'audit',
    'sync',
  ];
}
