import 'package:equatable/equatable.dart';
import 'registration_location.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/session/session.dart';

/// Service de l'établissement, avec son nombre de salles.
class ServiceDraft extends Equatable {
  const ServiceDraft({
    required this.name,
    required this.shortName,
    required this.roomCount,
    this.technical = false,
  });

  final String name;

  /// Nom court pour les puces (« Médecine int. »).
  final String shortName;
  final int roomCount;
  final bool technical;

  @override
  List<Object?> get props => [name, shortName, roomCount, technical];
}

/// Salle et ses lits.
class RoomDraft extends Equatable {
  const RoomDraft({
    required this.name,
    this.service = '',
    required this.prefix,
    required this.beds,
  });

  final String name;
  final String service;
  final String prefix;
  final List<String> beds;

  @override
  List<Object?> get props => [name, service, prefix, beds];
}

/// Rôle proposé, ses droits et ses cases cochées dans la grille des droits.
class RoleDraft extends Equatable {
  const RoleDraft({
    required this.name,
    required this.summary,
    required this.rights,
    this.scope,
    this.permissions = const {},
    this.isSystem = false,
  });

  final String name;

  /// Droits principaux, en étiquettes.
  final List<String> summary;

  /// Une case par droit de [RegistrationDraft.rights].
  final List<bool> rights;
  final String? scope;
  final Set<String> permissions;
  final bool isSystem;

  @override
  List<Object?> get props => [
    name,
    summary,
    rights,
    scope,
    permissions,
    isSystem,
  ];
}

/// Niveau de priorité et son délai d'alarme.
class PriorityLevelDraft extends Equatable {
  const PriorityLevelDraft({
    required this.label,
    required this.tone,
    required this.alarm,
  });

  final String label;
  final PriorityTone tone;
  final String alarm;

  @override
  List<Object?> get props => [label, tone, alarm];
}

/// Premier administrateur.
class AdminDraft extends Equatable {
  const AdminDraft({
    required this.lastName,
    required this.firstName,
    required this.function,
    required this.email,
  });

  final String lastName;
  final String firstName;
  final String function;
  final String email;

  @override
  List<Object?> get props => [lastName, firstName, function, email];
}

/// Inscription d'un établissement : tout ce que le responsable saisit.
///
/// Rien n'est propre à un hôpital : services, salles, rôles et priorités
/// viennent de la saisie.
class RegistrationDraft extends Equatable {
  const RegistrationDraft({
    required this.name,
    required this.types,
    required this.type,
    required this.country,
    required this.city,
    required this.timezone,
    required this.services,
    required this.newService,
    required this.suggestions,
    required this.organisation,
    required this.selectedService,
    required this.rooms,
    this.selectedRooms = const [],
    required this.newRoom,
    required this.roles,
    required this.rights,
    required this.matrix,
    required this.levels,
    required this.labReminder,
    required this.labReminderDetail,
    required this.admin,
    required this.codeDigits,
    required this.codeLength,
    required this.resendIn,
    required this.summary,
    this.session,
  });

  final String name;
  final List<String> types;
  final String type;
  final String country;
  final String city;
  final String timezone;
  List<String> get countryOptions => RegistrationLocation.countries;
  List<String> get cityOptions => RegistrationLocation.cities(country);

  /// Services déjà saisis à l'étape 2.
  final List<String> services;
  final String newService;
  final List<String> suggestions;

  /// Organisation complète (services et salles).
  final List<ServiceDraft> organisation;
  final int selectedService;
  final List<RoomDraft> rooms;

  final List<RoomDraft> selectedRooms;
  final RoomDraft newRoom;

  /// Rôles de la liste (téléphone).
  final List<RoleDraft> roles;

  /// Droits de la grille (ordinateur).
  final List<String> rights;

  /// Rôles de la grille des droits.
  final List<RoleDraft> matrix;
  final List<PriorityLevelDraft> levels;
  final String labReminder;
  final String labReminderDetail;
  final AdminDraft admin;
  final String codeDigits;
  final int codeLength;
  final String resendIn;

  /// Résumé de l'organisation créée (libellé, nombre).
  final List<(String, int)> summary;

  /// Session ouverte à la fin de l'inscription (`null` avant).
  final Session? session;

  RegistrationDraft copyWith({
    String? name,
    String? type,
    String? country,
    String? city,
    String? timezone,
    List<String>? services,
    String? newService,
    List<ServiceDraft>? organisation,
    int? selectedService,
    List<RoomDraft>? rooms,
    List<RoleDraft>? roles,
    List<PriorityLevelDraft>? levels,
    AdminDraft? admin,
    List<(String, int)>? summary,
    Session? session,
  }) => RegistrationDraft(
    name: name ?? this.name,
    types: types,
    type: type ?? this.type,
    country: country ?? this.country,
    city: city ?? this.city,
    timezone: timezone ?? this.timezone,
    services: services ?? this.services,
    newService: newService ?? this.newService,
    suggestions: suggestions,
    organisation: organisation ?? this.organisation,
    selectedService: selectedService ?? this.selectedService,
    rooms: rooms ?? this.rooms,
    selectedRooms:
        (selectedService ?? this.selectedService) <
            (services ?? this.services).length
        ? (rooms ?? this.rooms)
              .where(
                (room) =>
                    room.service ==
                    (services ?? this.services)[selectedService ??
                        this.selectedService],
              )
              .toList()
        : const [],
    newRoom: newRoom,
    roles: roles ?? this.roles,
    rights: rights,
    matrix: roles ?? this.roles,
    levels: levels ?? this.levels,
    labReminder: labReminder,
    labReminderDetail: labReminderDetail,
    admin: admin ?? this.admin,
    codeDigits: codeDigits,
    codeLength: codeLength,
    resendIn: resendIn,
    summary: summary ?? this.summary,
    session: session ?? this.session,
  );

  @override
  List<Object?> get props => [
    name,
    type,
    country,
    city,
    timezone,
    services,
    newService,
    organisation,
    selectedService,
    rooms,
    roles,
    matrix,
    levels,
    admin,
    summary,
    session,
  ];
}
