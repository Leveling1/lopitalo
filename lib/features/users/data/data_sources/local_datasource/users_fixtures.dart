import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';

/// Personnel fictif, pour l'affichage hors ligne.
abstract final class UsersFixtures {
  static const _grace = StaffMember(
    initials: 'MG',
    name: 'Mbuyi Grâce',
    role: 'Infirmière',
    service: 'Chirurgie',
    status: 'Actif',
    line: 'Infirmière · Chirurgie',
    tone: StatusTone.active,
  );
  static const _esther = StaffMember(
    initials: 'BE',
    name: 'Bokeli Esther',
    role: 'Infirmière',
    service: 'Maternité',
    status: 'À activer',
    line: 'Infirmière · Maternité',
    tone: StatusTone.pending,
  );

  static const data = StaffData(
    establishment: 'Hôpital Bonne Espérance',
    accountCount: 42,
    filters: ['Tous · 42', 'À activer · 3'],
    tabletFilters: ['Tous', 'À activer · 3'],
    desktopFilters: ['Tous · 42', 'À activer · 3', 'Suspendus · 1'],
    staff: [
      _grace,
      StaffMember(
        initials: 'NP',
        name: 'Ngoy Patrick',
        role: 'Infirmier',
        service: 'Chirurgie',
        status: 'Actif',
        line: 'Infirmier · Chirurgie',
        tone: StatusTone.active,
      ),
      StaffMember(
        initials: 'KM',
        name: 'Dr Kalala Michel',
        role: 'Médecin',
        service: 'Administrateur',
        status: 'Actif',
        line: 'Médecin · Administrateur',
        tone: StatusTone.active,
      ),
      StaffMember(
        initials: 'IJ',
        name: 'Dr Ilunga Jean',
        role: 'Médecin',
        service: 'Pédiatrie',
        status: 'Actif',
        line: 'Médecin · Pédiatrie',
        tone: StatusTone.active,
      ),
      StaffMember(
        initials: 'TS',
        name: 'Tshala Sarah',
        role: 'Laborantine',
        service: 'Tous',
        status: 'Actif',
        line: 'Laborantine',
        tone: StatusTone.active,
      ),
      _esther,
      StaffMember(
        initials: 'MA',
        name: 'Mukendi Alain',
        role: 'Infirmier',
        service: 'Médecine interne',
        status: 'Suspendu',
        line: 'Infirmier · Médecine interne',
        tone: StatusTone.inactive,
      ),
    ],
    selected: _grace,
    selectedStatus: 'Actif · dernière connexion 14:05',
    selectedFacts: [
      ('Rôle', 'Infirmière'),
      ('Services', 'Chirurgie'),
      ('Garde', 'Jour · 06:00–18:00'),
      ('Appareil', 'Téléphone de service n° 3'),
      ('Compte créé', '02/01/2027 par Dr Kalala M.'),
    ],
    activityTitle: "Activité aujourd'hui",
    activity: '12 relevés · 5 transmissions · 3 patients marqués « vu »',
    pending: _esther,
    pendingTitle: 'Compte à activer',
    pendingDetail: 'Invitation envoyée il y a 2 jours · expire dans 5 jours',
    pendingFacts: [
      ('Rôle', 'Infirmière', false),
      ('Services', 'Maternité', false),
      ('Téléphone', '+243 81 000 0000', true),
      ('Créé par', 'Dr Kalala M. · 10/01', false),
    ],
    newLastName: 'Bokeli',
    newFirstName: 'Esther',
    newPhone: '+243 81 000 0000',
    roles: [
      'Médecin',
      'Infirmier·ère',
      'Laborantin·e',
      'Direction',
      'Administrateur',
    ],
    role: 1,
    services: ['Chirurgie', 'Médecine interne', 'Pédiatrie', 'Maternité'],
    service: 3,
    code: ('K7M', '4QX'),
    codeHelp:
        'Esther scanne ce code ou tape les 6 caractères dans « Rejoindre un '
        'établissement ».',
    codeValidity: 'Valable 7 jours',
    codeValidityDetail: "jusqu'au 17/01 · usage unique",
    rolesTable: [
      ('Médecin', 6, 1),
      ('Infirmier·ère', 24, 2),
      ('Laborantin·e', 4, 0),
      ('Direction', 2, 0),
      ('Administrateur', 2, 0),
    ],
  );
}
