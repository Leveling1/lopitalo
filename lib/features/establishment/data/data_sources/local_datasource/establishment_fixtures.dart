import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Inscription fictive, pour l'affichage hors ligne.
abstract final class EstablishmentFixtures {
  static const data = RegistrationDraft(
    name: 'Hôpital Bonne Espérance',
    types: ['Hôpital', 'Clinique', 'Centre de santé', 'Autre'],
    type: 'Hôpital',
    country: 'RDC',
    city: 'Kinshasa',
    timezone: 'Kinshasa · UTC+1',
    services: ['Chirurgie', 'Médecine interne', 'Pédiatrie'],
    newService: 'Maternité',
    suggestions: ['Urgences', 'Réanimation', 'Laboratoire'],
    organisation: [
      ServiceDraft(name: 'Chirurgie', shortName: 'Chirurgie', roomCount: 2),
      ServiceDraft(
        name: 'Médecine interne',
        shortName: 'Médecine int.',
        roomCount: 3,
      ),
      ServiceDraft(name: 'Pédiatrie', shortName: 'Pédiatrie', roomCount: 2),
      ServiceDraft(name: 'Maternité', shortName: 'Maternité', roomCount: 2),
    ],
    selectedService: 0,
    rooms: [
      RoomDraft(
        name: 'Salle A',
        prefix: 'A',
        beds: ['A1', 'A2', 'A3', 'A4', 'A5', 'A6'],
      ),
      RoomDraft(name: 'Salle B', prefix: 'B', beds: ['B1', 'B2', 'B3', 'B4']),
    ],
    newRoom: RoomDraft(
      name: 'Salle C',
      prefix: 'C',
      beds: ['C1', 'C2', 'C3', 'C4'],
    ),
    roles: [
      RoleDraft(
        name: 'Administrateur',
        summary: ['Tout', 'Personnel', 'Paramètres'],
        rights: [],
      ),
      RoleDraft(
        name: 'Médecin',
        summary: ['Patients', 'Prescriptions', 'Examens'],
        rights: [],
      ),
      RoleDraft(
        name: 'Infirmier',
        summary: ['Patients', 'Constantes', 'Transmissions'],
        rights: [],
      ),
      RoleDraft(
        name: 'Laborantin',
        summary: ['Examens', 'Résultats'],
        rights: [],
      ),
    ],
    rights: [
      'Voir les patients',
      'Admettre, faire sortir',
      'Saisir les constantes',
      'Demander un examen',
      'Saisir un résultat',
      'Gérer le personnel',
      'Paramètres',
    ],
    matrix: [
      RoleDraft(
        name: 'Administrateur',
        summary: [],
        rights: [true, true, true, true, false, true, true],
      ),
      RoleDraft(
        name: 'Médecin',
        summary: [],
        rights: [true, true, true, true, false, false, false],
      ),
      RoleDraft(
        name: 'Infirmier',
        summary: [],
        rights: [true, false, true, true, false, false, false],
      ),
      RoleDraft(
        name: 'Laborantin',
        summary: [],
        rights: [true, false, false, false, true, false, false],
      ),
      RoleDraft(
        name: 'Direction',
        summary: [],
        rights: [true, false, false, false, false, true, false],
      ),
    ],
    levels: [
      PriorityLevelDraft(
        label: 'Standard',
        tone: PriorityTone.standard,
        alarm: "Pas d'alarme",
      ),
      PriorityLevelDraft(
        label: 'À surveiller',
        tone: PriorityTone.watch,
        alarm: 'Alarme si non vu depuis 4 h',
      ),
      PriorityLevelDraft(
        label: 'Prioritaire',
        tone: PriorityTone.urgent,
        alarm: 'Alarme si non vu depuis 2 h',
      ),
    ],
    labReminder: 'Rappeler le labo toutes les 10 min',
    labReminderDetail: "tant que l'examen urgent n'est pas reçu",
    admin: AdminDraft(
      lastName: 'Kalala',
      firstName: 'Michel',
      function: 'Médecin directeur',
      email: 'm.kalala@exemple.org',
    ),
    codeDigits: '481',
    codeLength: 6,
    resendIn: '0:45',
    summary: [('Services', 4), ('Salles', 9), ('Lits', 58), ('Rôles', 5)],
    session: Session(
      workspace: WorkspaceKind.direction,
      initials: 'MK',
      fullName: 'Dr Kalala Michel',
      roleLabel: 'Administrateur',
      serviceName: 'Direction',
      establishmentName: 'Hôpital Bonne Espérance',
      syncStatus: 'Hors ligne · à jour il y a 2 min',
      serviceOptions: [
        'Chirurgie',
        'Médecine interne',
        'Pédiatrie',
        'Maternité',
      ],
    ),
  );
}
