import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';

/// État de synchronisation fictif, pour l'affichage hors ligne.
abstract final class SyncFixtures {
  static const data = SyncData(
    stateTitle: 'Hors ligne',
    stateTitleDesktop: 'Ce poste est hors ligne',
    stateDetail:
        'Dernier échange avec le serveur : hier 18:40. Les données restent '
        'sur ce téléphone.',
    pendingCount: 20,
    pending: [
      ('Relevés', 12),
      ('Transmissions', 5),
      ('Admissions et sorties', 1),
      ('Examens', 2),
    ],
    pendingSummary: '12 relevés · 5 transmissions · 1 admission · 2 examens',
    nearby: [
      ('Téléphone de Ngoy P.', 'Chirurgie · à 2 m · 6 changements'),
      ('Tablette du labo', 'Laboratoire · à jour'),
    ],
    establishment: 'Hôpital Bonne Espérance',
    countdown: '0:42',
    partner: 'Téléphone de Ngoy P.',
    sent: 14,
    toSend: 20,
    received: 6,
    toReceive: 6,
    receivedDetail: 'Reçu : 4 relevés, 2 transmissions',
    conflictSubject: 'Mbala Kevin · A3 · sortie prévue',
    conflictIntro:
        'Deux personnes ont modifié cette information sans réseau. Choisissez '
        "celle à garder ; l'autre reste dans l'historique.",
    versions: [
      ConflictVersion('Sur ce téléphone', '15/01', 'Dr Kalala M. · 10:30'),
      ConflictVersion('Reçue de Ngoy P.', '16/01', 'Ngoy P. · 11:05'),
    ],
    conflictNote:
        'Les relevés et les notes ne sont jamais en conflit : tout est gardé. '
        'Seules les informations uniques (lit, priorité, date de sortie) '
        'demandent un choix.',
    devices: [
      SyncDevice(
        name: 'Téléphone de Mbuyi G.',
        service: 'Chirurgie',
        lastExchange: 'il y a 2 min',
        pending: '0',
        status: 'À jour',
        tone: StatusTone.active,
      ),
      SyncDevice(
        name: 'Téléphone de Ngoy P.',
        service: 'Chirurgie',
        lastExchange: 'hier 18:40',
        pending: '6',
        status: 'En retard',
        tone: StatusTone.pending,
        late: true,
      ),
      SyncDevice(
        name: 'Tablette du service',
        service: 'Chirurgie',
        lastExchange: 'il y a 5 min',
        pending: '0',
        status: 'À jour',
        tone: StatusTone.active,
      ),
      SyncDevice(
        name: 'Tablette du labo',
        service: 'Laboratoire',
        lastExchange: 'il y a 12 min',
        pending: '0',
        status: 'À jour',
        tone: StatusTone.active,
      ),
      SyncDevice(
        name: 'Téléphone de Bokeli E.',
        service: 'Maternité',
        lastExchange: 'jamais',
        pending: '—',
        status: 'Jamais connecté',
        tone: StatusTone.inactive,
      ),
    ],
  );
}
