import 'package:equatable/equatable.dart';
import 'sync_conflict.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Appareil de l'établissement et son état de synchronisation.
class SyncDevice extends Equatable {
  const SyncDevice({
    required this.name,
    required this.service,
    required this.lastExchange,
    required this.pending,
    required this.status,
    required this.tone,
    this.late = false,
  });

  final String name;
  final String service;
  final String lastExchange;
  final String pending;
  final String status;
  final StatusTone tone;
  final bool late;

  @override
  List<Object?> get props => [
    name,
    service,
    lastExchange,
    pending,
    status,
    tone,
    late,
  ];
}

/// Version d'une information modifiée hors ligne.
class ConflictVersion extends Equatable {
  const ConflictVersion(this.origin, this.value, this.author);

  final String origin;
  final String value;
  final String author;

  @override
  List<Object?> get props => [origin, value, author];
}

/// Tout ce qu'affichent les écrans de la synchronisation.
class SyncData extends Equatable {
  const SyncData({
    required this.stateTitle,
    required this.stateTitleDesktop,
    required this.stateDetail,
    required this.pendingCount,
    required this.pending,
    required this.pendingSummary,
    required this.nearby,
    required this.establishment,
    required this.countdown,
    required this.partner,
    required this.sent,
    required this.toSend,
    required this.received,
    required this.toReceive,
    required this.receivedDetail,
    required this.conflictSubject,
    required this.conflictIntro,
    required this.versions,
    required this.conflictNote,
    required this.devices,
    this.conflicts = const [],
  });

  final List<SyncConflict> conflicts;
  final String stateTitle;
  final String stateTitleDesktop;
  final String stateDetail;
  final int pendingCount;

  /// Type de changement, nombre.
  final List<(String, int)> pending;
  final String pendingSummary;

  /// Appareils à portée : nom, précision.
  final List<(String, String)> nearby;
  final String establishment;

  /// Temps avant le prochain code (« 0:42 »).
  final String countdown;
  final String partner;
  final int sent;
  final int toSend;
  final int received;
  final int toReceive;
  final String receivedDetail;
  final String conflictSubject;
  final String conflictIntro;
  final List<ConflictVersion> versions;
  final String conflictNote;
  final List<SyncDevice> devices;

  @override
  List<Object?> get props => [
    stateTitle,
    stateTitleDesktop,
    stateDetail,
    pendingCount,
    pending,
    pendingSummary,
    nearby,
    establishment,
    countdown,
    partner,
    sent,
    toSend,
    received,
    toReceive,
    receivedDetail,
    conflictSubject,
    conflictIntro,
    versions,
    conflictNote,
    devices,
    conflicts,
  ];
}
