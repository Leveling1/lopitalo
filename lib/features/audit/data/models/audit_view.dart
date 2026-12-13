import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';

/// Adapte les événements aux trois présentations existantes.
abstract final class AuditView {
  static AuditData data({
    required List<AuditEvent> events,
    required List<AuditEvent> recordEvents,
    required String patient,
    required String service,
    required List<(String, String)> accounts,
    required bool canReadAccesses,
    required String day,
    required bool accesses,
  }) {
    final selected = events.firstOrNull;
    return AuditData(
      service: service,
      day: day,
      events: events,
      patient: patient,
      recordIntro: accesses
          ? 'Ouvertures, onglets consultés, exports et impressions de ce dossier.'
          : 'Toutes les modifications de ce dossier depuis l’admission.',
      recordEvents: recordEvents,
      table: events,
      selectedTitle: selected?.action ?? 'Aucun événement',
      selectedTime: selected?.time ?? '',
      selectedChange: selected?.change ?? ('—', '—'),
      selectedFacts: selected?.facts ?? const [],
      selectedNote:
          'L’heure est celle de l’action sur l’appareil, même hors ligne. '
          'La réception par le serveur est indiquée séparément.',
      periods: const ['Tout', "Aujourd’hui", '7 jours'],
      types: const [
        'Tout',
        'Admissions et sorties',
        'Priorités',
        'Relevés',
        'Examens',
        'Comptes',
      ],
      resultCount: events.length,
      desktopFilters: ['Tout · ${events.length}'],
      accounts: accounts,
      canReadAccesses: canReadAccesses,
    );
  }
}
