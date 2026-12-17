import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// État d'un lit.
enum BedState { occupied, free, unavailable }

/// Filtre du plan des lits.
enum WardBedFilter { all, priority, watch, free }

/// Lit du plan, avec son patient s'il est occupé.
class WardBed extends Equatable {
  const WardBed({
    this.bedId = '',
    this.admissionId,
    required this.bed,
    required this.room,
    this.state = BedState.occupied,
    this.patient,
    this.priority,
    this.tone = PriorityTone.standard,
    this.diagnosis,
    this.day,
    this.late,
    this.note,
  });

  const WardBed.free(this.bed, this.room, {this.bedId = ''})
    : state = BedState.free,
      admissionId = null,
      patient = null,
      priority = null,
      tone = PriorityTone.standard,
      diagnosis = null,
      day = null,
      late = null,
      note = null;

  final String bedId;

  /// Séjour du patient couché dans ce lit.
  final String? admissionId;
  final String bed;
  final String room;
  final BedState state;
  final String? patient;
  final String? priority;
  final PriorityTone tone;
  final String? diagnosis;

  /// Jour d'hospitalisation (« J+2 »).
  final String? day;

  /// Temps sans visite, quand l'alarme est dépassée.
  final String? late;

  /// Raison d'indisponibilité (« Nettoyage »).
  final String? note;

  @override
  List<Object?> get props => [
    bedId,
    admissionId,
    bed,
    state,
    patient,
    priority,
    tone,
    diagnosis,
    day,
    late,
    note,
  ];
}

/// Salle et ses lits.
class WardRoom extends Equatable {
  const WardRoom({
    this.id = '',
    this.prefix = '',
    required this.name,
    required this.occupancy,
    required this.beds,
    this.summary = '',
  });

  final String id;
  final String prefix;
  final String name;

  /// « 5 sur 6 », « 2 sur 4 · C2 indisponible ».
  final String occupancy;
  final List<WardBed> beds;

  /// Description pour l'écran « Salles et lits » (« 6 lits · A1 à A6 »).
  final String summary;

  @override
  List<Object?> get props => [id, name, prefix, occupancy, beds, summary];
}

/// Fiche courte du lit sélectionné.
class BedDetail extends Equatable {
  const BedDetail({
    this.admissionId = '',
    required this.bed,
    required this.patient,
    required this.priority,
    required this.tone,
    required this.identity,
    required this.stay,
    required this.alarm,
    required this.alarmDetail,
    required this.alarmDetailShort,
    required this.facts,
    required this.lastReading,
    required this.lastReadingTime,
  });

  final String admissionId;
  final String bed;
  final String patient;
  final String priority;
  final PriorityTone tone;

  /// « 34 ans · homme · Appendicite opérée ».
  final String identity;

  /// « Appendicite opérée · J+1 ».
  final String stay;
  final String alarm;
  final String alarmDetail;
  final String alarmDetailShort;

  /// Admission, sortie prévue, médecin.
  final List<(String, String, bool)> facts;
  final String lastReading;
  final String lastReadingTime;

  @override
  List<Object?> get props => [
    admissionId,
    bed,
    patient,
    priority,
    tone,
    identity,
    stay,
    alarm,
    alarmDetail,
    alarmDetailShort,
    facts,
    lastReading,
    lastReadingTime,
  ];
}

/// Service de soins accessible au compte et nombre de lits libres.
class WardService extends Equatable {
  const WardService(this.id, this.name, this.freeCount);
  final String id;
  final String name;
  final int freeCount;
  String get availability =>
      '$freeCount lit${freeCount > 1 ? 's' : ''} libre${freeCount > 1 ? 's' : ''}';
  @override
  List<Object?> get props => [id, name, freeCount];
}

/// Plan des lits d'un service.
class WardPlan extends Equatable {
  const WardPlan({
    this.serviceId = '',
    required this.service,
    required this.patientCount,
    required this.freeCount,
    required this.filters,
    required this.rooms,
    required this.selected,
    required this.transferPatient,
    required this.transferFrom,
    required this.transferBeds,
    required this.transferTo,
    required this.transferReasons,
    required this.newRoom,
    this.transferToId = '',
    this.services = const [],
    this.details = const {},
  });

  final String serviceId;
  final String service;
  final List<WardService> services;
  final int patientCount;
  final int freeCount;

  /// Filtres, leur libellé et leur nombre de lits (« Tous · 18 »).
  final List<(WardBedFilter, String, int)> filters;
  final List<WardRoom> rooms;

  /// Patients du service qui ont un lit, dans l'ordre des lits.
  List<WardBed> get occupiedBeds => [
    for (final room in rooms)
      for (final bed in room.beds)
        if (bed.state == BedState.occupied) bed,
  ];

  /// Lit occupé affiché à droite ; `null` si le service est vide.
  final BedDetail? selected;

  /// Détail de chaque lit occupé, par identifiant de lit.
  final Map<String, BedDetail> details;

  final String transferPatient;
  final String transferFrom;
  final List<WardBed> transferBeds;
  final String transferTo;
  final String transferToId;
  final List<String> transferReasons;

  /// Salle proposée à l'ajout.
  final WardRoom newRoom;

  @override
  List<Object?> get props => [
    serviceId,
    service,
    services,
    filters,
    rooms,
    selected,
    details,
    transferFrom,
    transferBeds,
    transferTo,
    transferToId,
    newRoom,
  ];
}
