import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';

/// Alertes fictives, pour l'affichage hors ligne.
abstract final class AlertsFixtures {
  static const _notSeen = AlertItem(
    kind: AlertKind.notSeen,
    title: 'Prioritaire non vu',
    subtitle: 'A3 · Mbala Kevin · depuis 4 h 10',
    time: '12:05',
    patient: 'Mbala Kevin',
    bed: 'A3',
    duration: '4 h 10',
    notified: 'Équipe de garde',
    urgent: true,
  );
  static const _result = AlertItem(
    kind: AlertKind.result,
    title: 'Résultat disponible',
    subtitle: 'Hémogramme · A3 · 2 valeurs hors norme',
    time: '14:22',
    patient: 'Mbala Kevin',
    bed: 'A3',
    duration: '—',
    notified: 'Dr Kalala M.',
  );
  static const _discharge = AlertItem(
    kind: AlertKind.dischargeOverdue,
    title: 'Sortie prévue dépassée',
    subtitle: 'A6 · Lunda Pierre · prévue le 11/01',
    time: '08:00',
    patient: 'Lunda Pierre',
    bed: 'A6',
    duration: '—',
    notified: 'Dr Kalala M.',
  );
  static const _reminder = AlertItem(
    kind: AlertKind.reminder,
    title: 'Rappel',
    subtitle: 'Contrôler la température · B2',
    time: '13:00',
    patient: 'Nsimba Jeanne',
    bed: 'B2',
    duration: '—',
    notified: 'Équipe de garde',
  );
  static const _exam = AlertItem(
    kind: AlertKind.urgentExam,
    title: 'Examen urgent non reçu',
    subtitle: 'Glycémie · P4 · Ilunga Béni',
    time: '13:53',
    patient: 'Ilunga Béni',
    bed: 'P4',
    duration: '12 min',
    notified: 'Laboratoire',
    urgent: true,
  );

  static const data = AlertsData(
    service: 'Chirurgie',
    tabs: ['À traiter · 4', 'Traitées'],
    alerts: [_notSeen, _result, _discharge, _reminder],
    tableFilters: ['À traiter · 5', "Traitées aujourd'hui · 12"],
    table: [_notSeen, _exam, _result, _discharge, _reminder],
    detailTitle: 'Prioritaire non vu',
    detailPatient: 'Mbala Kevin · A3',
    detailPriority: 'Prioritaire',
    detailTone: PriorityTone.urgent,
    detailLastVisit: '07:55 · Ngoy P.',
    detailThreshold: '2 h · dépassé de 2 h 10',
    detailNotified: 'Équipe de garde (3)',
    headsUpTitle: 'A3 · Prioritaire non vu',
    headsUpDetail: 'Mbala Kevin · depuis 2 h 00',
    reminderKind: 'Examen urgent non reçu',
    reminderWait: '40 min',
    reminderExam: 'Hémogramme',
    reminderPlace: 'Chirurgie · A3 · Mbala Kevin',
    reminderDetail: 'Demandé à 13:25 · rappel n° 4',
    newText: 'Contrôler la température',
    newPatient: 'A3 · Mbala Kevin',
    newWhen: ['Dans 1 h', '16:00'],
    newRepeat: ['Une fois', 'Toutes les 4 h', 'Chaque garde'],
    newFor: ['Équipe de garde', 'Moi', 'Un rôle'],
    settings: [
      AlertSetting('Patient non vu', 'Selon le niveau de priorité'),
      AlertSetting(
        'Examen urgent',
        'Toutes les 10 min · ne peut pas être coupé',
        locked: true,
      ),
      AlertSetting('Résultat disponible', 'Pour mes patients'),
      AlertSetting('Rappels', 'Créés par moi ou mon équipe'),
      AlertSetting('Sortie prévue dépassée', 'Le matin à 8 h', value: false),
    ],
    soundSettings: [
      AlertSetting('Vibrer', null),
      AlertSetting('Son même en mode silencieux', null),
    ],
  );
}
