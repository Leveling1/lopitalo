import 'package:equatable/equatable.dart';

/// Action enregistrée dans le journal.
class AuditEvent extends Equatable {
  const AuditEvent({
    required this.time,
    required this.text,
    required this.by,
    this.change,
    this.detail,
    this.author,
    this.authorRole,
    this.action,
    this.record,
    this.id = '',
    this.accountId,
    this.patientId,
    this.admissionId,
    this.device = '',
    this.tableName = '',
    this.operation = '',
    this.occurredAt,
    this.receivedAt,
    this.facts = const [],
  });

  final String id;
  final String? accountId;
  final String? patientId;
  final String? admissionId;
  final String device;
  final String tableName;
  final String operation;
  final DateTime? occurredAt;
  final DateTime? receivedAt;
  final List<(String, String, bool)> facts;
  final String time;

  /// Texte de l'action, par morceaux (gras ou non).
  final List<(String, bool)> text;

  /// Auteur et service (« Mbuyi G. · Chirurgie »).
  final String by;

  /// Modification : ancienne valeur, nouvelle valeur.
  final (String, String)? change;

  /// Valeurs sans modification (« 38,6 °C · 135/85 »).
  final String? detail;

  /// Colonnes du tableau (ordinateur).
  final String? author;
  final String? authorRole;
  final String? action;
  final String? record;

  @override
  List<Object?> get props => [
    id,
    time,
    text,
    by,
    change,
    detail,
    author,
    authorRole,
    action,
    record,
    accountId,
    patientId,
    admissionId,
    device,
    tableName,
    operation,
    occurredAt,
    receivedAt,
    facts,
  ];
}

/// Tout ce qu'affichent les écrans de l'historique.
class AuditData extends Equatable {
  const AuditData({
    required this.service,
    required this.day,
    required this.events,
    required this.patient,
    required this.recordIntro,
    required this.recordEvents,
    required this.table,
    required this.selectedTitle,
    required this.selectedTime,
    required this.selectedChange,
    required this.selectedFacts,
    required this.selectedNote,
    required this.periods,
    required this.types,
    required this.resultCount,
    required this.desktopFilters,
    this.accounts = const [],
    this.canReadAccesses = false,
  });

  final List<(String, String)> accounts;
  final bool canReadAccesses;
  final String service;

  /// « Jeudi 12 janvier ».
  final String day;
  final List<AuditEvent> events;
  final String patient;
  final String recordIntro;
  final List<AuditEvent> recordEvents;
  final List<AuditEvent> table;
  final String selectedTitle;

  /// Heure de l'action sélectionnée (repère dans la liste).
  final String selectedTime;
  final (String, String) selectedChange;
  final List<(String, String, bool)> selectedFacts;
  final String selectedNote;
  final List<String> periods;
  final List<String> types;
  final int resultCount;
  final List<String> desktopFilters;

  @override
  List<Object?> get props => [
    service,
    day,
    events,
    recordEvents,
    patient,
    table,
    selectedFacts,
    accounts,
    canReadAccesses,
  ];
}
