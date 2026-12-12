import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';

/// Transmissions fictives, pour l'affichage hors ligne.
abstract final class HandoverFixtures {
  static const data = HandoverData(
    patient: 'Mbala Kevin · A3',
    shift: 'Garde de jour',
    shiftDate: '12/01',
    service: 'Chirurgie',
    notes: [
      HandoverNote(
        'GM',
        'Mbuyi Grâce',
        '14:10',
        'Fièvre à 38,6 avec frissons. Paracétamol 1 g donné. Recontrôler à '
            '16 h.',
        task: '16:00',
      ),
      HandoverNote(
        'MK',
        'Dr Kalala Michel',
        '10:30',
        'Pansement propre. Hémogramme demandé en urgence.',
      ),
      HandoverNote(
        'NP',
        'Ngoy Patrick',
        '06:45',
        'Nuit calme. A dormi. Diurèse correcte.',
      ),
    ],
    todo: [
      CareTask(
        'Contrôler la température',
        'B2 · Nsimba Jeanne',
        '13:00',
        late: true,
      ),
      CareTask('Contrôler la température', 'A3 · Mbala Kevin', '16:00'),
      CareTask('Changer le pansement', 'A5 · Kasongo Daniel', '17:00'),
      CareTask('Glycémie avant repas', 'B4 · Kabedi Rose', '18:30'),
    ],
    doneCount: 7,
    recentDone: [
      CareTask('Antibiotique IV', 'A3 · par Mbuyi G.', '12:00', done: true),
    ],
    relayTitle: 'Relève de garde',
    relayShift: 'Jour → nuit · 18:00',
    relayIntro:
        "À lire par l'équipe de nuit. Les patients prioritaires d'abord.",
    relayCount: 4,
    relayTotal: 18,
    relay: [
      RelayEntry(
        'A3',
        'Mbala Kevin',
        'Prioritaire',
        PriorityTone.urgent,
        'Fièvre 38,6 depuis ce matin, hémogramme urgent en cours. Recontrôler '
            'température à 16 h.',
      ),
      RelayEntry(
        'B2',
        'Nsimba Jeanne',
        'À surveiller',
        PriorityTone.watch,
        'Douleurs abdominales, pas de selles. Surveiller la diurèse.',
      ),
      RelayEntry(
        'A4',
        'Nzuzi Emmanuel',
        'À surveiller',
        PriorityTone.watch,
        'Plâtre refait ce matin. Surveiller la circulation des orteils.',
      ),
      RelayEntry(
        'A5',
        'Kasongo Daniel',
        'Standard',
        PriorityTone.standard,
        'RAS. Sortie prévue demain.',
      ),
    ],
    taskTimes: ['Dans 1 h', '16:00', 'Fin de garde'],
    taskTime: 1,
    recipients: ['Équipe de garde', 'Moi'],
  );
}
