import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

/// Accueil fictif, pour l'affichage hors ligne.
abstract final class HomeFixtures {
  static const data = HomeOverview(
    alarm: HomeAlarm(
      title: 'Lit A3 · non vu depuis 4 h 10',
      subtitle: 'Mbala Kevin · Prioritaire',
    ),
    todos: [
      HomeTodo(
        bed: 'A3',
        patient: 'Mbala Kevin',
        priority: 'Prioritaire',
        tone: PriorityTone.urgent,
        reason: 'Non vu depuis 4 h 10',
        reasonKind: TodoReason.notSeen,
        alert: true,
      ),
      HomeTodo(
        bed: 'B2',
        patient: 'Nsimba Jeanne',
        priority: 'À surveiller',
        tone: PriorityTone.watch,
        reason: 'Température 38,6 °C à 14:05',
        reasonKind: TodoReason.temperature,
        alert: true,
      ),
      HomeTodo(
        bed: 'A5',
        patient: 'Kasongo Daniel',
        priority: 'Standard',
        tone: PriorityTone.standard,
        reason: 'Résultat disponible : hémogramme',
        reasonKind: TodoReason.result,
      ),
    ],
    serviceFigures: [
      HomeFigure('18', 'patients'),
      HomeFigure('6', 'lits libres'),
      HomeFigure('2', 'sorties prévues'),
      HomeFigure('4', 'examens en cours'),
    ],
    tasksDeadline: '18:00',
    tasks: [
      HomeTask('Contrôler la température', 'B2 · 16:00'),
      HomeTask('Changer le pansement', 'A5 · 17:00'),
    ],
    labReminder: 'rappel toutes les 10 min',
    urgentQueue: [
      QueueEntry(
        exam: 'Hémogramme',
        where: 'Chirurgie · A3 · Mbala Kevin',
        wait: '40 min',
        step: 'reçu',
        urgent: true,
      ),
      QueueEntry(
        exam: 'Glycémie',
        where: 'Pédiatrie · P4 · Ilunga Béni',
        wait: '12 min',
        step: 'à recevoir',
        urgent: true,
      ),
    ],
    pendingQueue: [
      QueueEntry(
        exam: 'Créatinine',
        where: 'Médecine int. · M2 · Lukusa Thomas',
        wait: '1 h 05',
        step: 'demandé',
      ),
      QueueEntry(
        exam: 'Goutte épaisse',
        where: 'Chirurgie · B2 · Nsimba Jeanne',
        wait: '48 min',
        step: 'demandé',
      ),
    ],
    inProgressCount: 4,
    directionFigures: [
      HomeFigure('50', 'patients'),
      HomeFigure('20', 'lits libres'),
      HomeFigure('3', 'alertes', alert: true),
    ],
    occupancy: [
      ServiceOccupancy('Chirurgie', 18, 24),
      ServiceOccupancy('Médecine interne', 18, 20),
      ServiceOccupancy('Pédiatrie', 8, 14),
      ServiceOccupancy('Maternité', 6, 12),
    ],
    todayFigures: [HomeFigure('5', 'Admissions'), HomeFigure('3', 'Sorties')],
    kpis: [
      (HomeFigure('50', 'Patients hospitalisés'), null),
      (HomeFigure('20', 'Lits libres'), 'sur 70'),
      (HomeFigure('3', 'Alertes en cours', alert: true), null),
      (HomeFigure('2', 'Examens urgents en attente', alert: true), null),
    ],
    flow: DailyFlow(
      days: [
        '30/12', '', '01/01', '', '03/01', '', '05/01', //
        '', '07/01', '', '09/01', '', '11/01', '12/01',
      ],
      admissions: [4, 6, 3, 5, 7, 2, 4, 5, 6, 3, 8, 4, 5, 5],
      discharges: [3, 4, 5, 3, 4, 4, 2, 6, 4, 5, 3, 6, 3, 3],
      summary:
          'Sur 14 jours : 67 admissions, 55 sorties. Le nombre de patients a '
          'augmenté de 12.',
    ),
    openAlerts: [
      OpenAlert(
        'A3',
        'Mbala Kevin',
        'Chirurgie',
        'Prioritaire non vu',
        '4 h 10',
      ),
      OpenAlert(
        'P4',
        'Ilunga Béni',
        'Pédiatrie',
        'Glycémie urgente non reçue',
        '12 min',
      ),
    ],
  );
}
