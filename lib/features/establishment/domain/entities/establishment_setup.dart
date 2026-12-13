import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Ce que l'assistant d'inscription a recueilli : tout ce qu'il faut pour
/// créer l'établissement sur le premier appareil, sans internet.
class EstablishmentSetup extends Equatable {
  const EstablishmentSetup({
    required this.name,
    required this.type,
    required this.country,
    required this.city,
    required this.timezone,
    required this.services,
    required this.roles,
    required this.priorities,
    required this.labReminderMin,
    required this.owner,
  });

  final String name;
  final String type;
  final String country;
  final String city;
  final String timezone;
  final List<ServiceSetup> services;
  final List<RoleSetup> roles;
  final List<PrioritySetup> priorities;

  /// Rappel du labo pour un examen urgent sans résultat (minutes).
  final int labReminderMin;
  final OwnerSetup owner;

  EstablishmentSetup copyWith({
    String? name,
    String? type,
    String? country,
    String? city,
    String? timezone,
    List<ServiceSetup>? services,
    List<RoleSetup>? roles,
    List<PrioritySetup>? priorities,
    int? labReminderMin,
    OwnerSetup? owner,
  }) => EstablishmentSetup(
    name: name ?? this.name,
    type: type ?? this.type,
    country: country ?? this.country,
    city: city ?? this.city,
    timezone: timezone ?? this.timezone,
    services: services ?? this.services,
    roles: roles ?? this.roles,
    priorities: priorities ?? this.priorities,
    labReminderMin: labReminderMin ?? this.labReminderMin,
    owner: owner ?? this.owner,
  );

  @override
  List<Object?> get props => [
    name,
    type,
    country,
    city,
    timezone,
    services,
    roles,
    priorities,
    labReminderMin,
    owner,
  ];
}

/// Un service (unité de soins) ou un plateau technique (laboratoire…).
class ServiceSetup extends Equatable {
  const ServiceSetup({
    required this.name,
    required this.shortName,
    this.technical = false,
    this.rooms = const [],
  });

  final String name;
  final String shortName;

  /// Plateau technique (labo, radio) : pas de lits.
  final bool technical;
  final List<RoomSetup> rooms;

  ServiceSetup copyWith({List<RoomSetup>? rooms}) => ServiceSetup(
    name: name,
    shortName: shortName,
    technical: technical,
    rooms: rooms ?? this.rooms,
  );

  @override
  List<Object?> get props => [name, shortName, technical, rooms];
}

class RoomSetup extends Equatable {
  const RoomSetup({
    required this.name,
    required this.prefix,
    required this.beds,
  });

  final String name;
  final String prefix;
  final List<String> beds;

  @override
  List<Object?> get props => [name, prefix, beds];
}

class RoleSetup extends Equatable {
  const RoleSetup({
    required this.name,
    required this.scope,
    required this.permissions,
    this.isSystem = false,
  });

  final String name;

  /// Voir `RoleScopes`.
  final String scope;
  final Set<String> permissions;

  /// Rôle du propriétaire : ne peut pas perdre la gestion des comptes.
  final bool isSystem;

  RoleSetup copyWith({String? name, Set<String>? permissions}) => RoleSetup(
    name: name ?? this.name,
    scope: scope,
    permissions: permissions ?? this.permissions,
    isSystem: isSystem,
  );

  @override
  List<Object?> get props => [name, scope, permissions, isSystem];
}

class PrioritySetup extends Equatable {
  const PrioritySetup({
    required this.name,
    required this.tone,
    this.unseenDelayMin,
  });

  final String name;
  final PriorityTone tone;

  /// Délai « non vu » par défaut ; `null` : pas d'alarme.
  final int? unseenDelayMin;

  @override
  List<Object?> get props => [name, tone, unseenDelayMin];
}

/// Le propriétaire : seul compte avec un e-mail et un mot de passe classiques.
class OwnerSetup extends Equatable {
  const OwnerSetup({
    required this.lastName,
    required this.firstName,
    required this.jobTitle,
    required this.email,
    required this.password,
  });

  final String lastName;
  final String firstName;
  final String jobTitle;
  final String email;
  final String password;

  OwnerSetup copyWith({
    String? lastName,
    String? firstName,
    String? jobTitle,
    String? email,
    String? password,
  }) => OwnerSetup(
    lastName: lastName ?? this.lastName,
    firstName: firstName ?? this.firstName,
    jobTitle: jobTitle ?? this.jobTitle,
    email: email ?? this.email,
    password: password ?? this.password,
  );

  @override
  List<Object?> get props => [lastName, firstName, jobTitle, email, password];

  /// Jamais de mot de passe dans un journal ou un message d'erreur.
  @override
  bool get stringify => false;
}

/// Établissement créé.
class RegistrationResult extends Equatable {
  const RegistrationResult({
    required this.establishmentCode,
    required this.ownerUsername,
  });

  /// Préfixe des identifiants (`HBE7K`).
  final String establishmentCode;
  final String ownerUsername;

  @override
  List<Object?> get props => [establishmentCode, ownerUsername];
}
