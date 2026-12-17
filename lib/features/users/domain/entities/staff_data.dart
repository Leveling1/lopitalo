import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Membre du personnel.
class StaffMember extends Equatable {
  const StaffMember({
    required this.id,
    required this.username,
    required this.accountStatus,
    required this.initials,
    required this.name,
    required this.role,
    required this.service,
    required this.status,
    required this.tone,
    required this.line,
    this.roleNames = const [],
    this.serviceNames = const [],
    this.roleIds = const [],
    this.unitIds = const [],
  });

  final String id;

  /// Nom d'utilisateur interne, unique (`HBE7K-gmbuyi`).
  final String username;

  /// État du compte : `pending`, `active` ou `disabled`.
  final String accountStatus;
  final String initials;
  final String name;
  final String role;
  final List<String> roleNames;
  final List<String> serviceNames;

  /// Identifiants du rôle et des services du compte (formulaire de
  /// modification).
  final List<String> roleIds;
  final List<String> unitIds;
  final String service;
  final String status;
  final StatusTone tone;

  /// Rôle et services, sous le nom (« Infirmière · Chirurgie »).
  final String line;

  bool get isPending => accountStatus == 'pending';
  bool get isDisabled => accountStatus == 'disabled';

  @override
  List<Object?> get props => [
    id,
    name,
    role,
    service,
    status,
    accountStatus,
    roleNames,
    serviceNames,
    roleIds,
    unitIds,
  ];
}

/// Tout ce qu'affichent les écrans du personnel.
class StaffData extends Equatable {
  const StaffData({
    required this.establishment,
    required this.accountCount,
    required this.filters,
    required this.tabletFilters,
    required this.desktopFilters,
    required this.staff,
    required this.selected,
    required this.selectedStatus,
    required this.selectedFacts,
    required this.activityTitle,
    required this.activity,
    required this.pendingTitle,
    required this.pendingDetail,
    required this.pendingFacts,
    required this.roles,
    required this.roleIds,
    required this.role,
    required this.services,
    required this.serviceIds,
    required this.service,
    required this.rolesTable,
  });

  final String establishment;
  final int accountCount;
  final List<String> filters;
  final List<String> tabletFilters;
  final List<String> desktopFilters;
  final List<StaffMember> staff;

  /// Membre affiché (fiche, panneau de droite).
  final StaffMember selected;
  final String selectedStatus;
  final List<(String, String)> selectedFacts;
  final String activityTitle;
  final String activity;

  /// État du compte du membre affiché (bandeau de la fiche).
  final String pendingTitle;
  final String pendingDetail;
  final List<(String, String, bool)> pendingFacts;

  /// Rôles et services définis par l'établissement.
  final List<String> roles;
  final List<String> roleIds;

  /// Rôle proposé par défaut pour un nouveau compte.
  final int role;
  final List<String> services;
  final List<String> serviceIds;
  final int service;

  /// Rôle, comptes, à activer.
  final List<(String, int, int)> rolesTable;

  /// Membre de la fiche (même membre que [selected]).
  StaffMember get pending => selected;

  @override
  List<Object?> get props => [
    establishment,
    staff,
    selected,
    selectedFacts,
    activity,
    pendingDetail,
    roles,
    services,
    rolesTable,
  ];
}

/// Code d'activation qui vient d'être créé : montré une seule fois, jamais
/// enregistré en clair (docs/securite.md §4.2).
class IssuedCode extends Equatable {
  const IssuedCode({
    required this.accountId,
    required this.name,
    required this.firstName,
    required this.establishmentCode,
    required this.code,
    required this.expiresAt,
    required this.validity,
    required this.validityDetail,
    this.publicationError,
    this.published = false,
  });

  final String accountId;

  /// Nom, postnom et prénom.
  final String name;
  final String firstName;

  /// Code de l'établissement, demandé à chaque connexion.
  final String establishmentCode;
  final String code;

  /// Identifiant de connexion : `NOM POSTNOM PRÉNOM`.
  String get loginIdentifier => name.toUpperCase();
  final DateTime expiresAt;

  /// « Valable 7 jours », « jusqu'au 21/01 · usage unique ».
  final String validity;
  final String validityDetail;
  final bool published;
  final String? publicationError;

  String get qrPayload =>
      jsonEncode({'kind': 'lopitalo.invite.v1', 'code': code});

  IssuedCode withPublication({required bool published, String? error}) =>
      IssuedCode(
        accountId: accountId,
        name: name,
        firstName: firstName,
        establishmentCode: establishmentCode,
        code: code,
        expiresAt: expiresAt,
        validity: validity,
        validityDetail: validityDetail,
        published: published,
        publicationError: error,
      );

  /// Texte de l'invitation à partager (WhatsApp, e-mail, SMS…). Il ne
  /// contient aucune donnée de patient.
  String get shareMessage {
    final (first, second) = halves;
    return 'Bonjour $firstName,\n\n'
        'Voici votre invitation Lopitalo.\n'
        "Code d'activation : $first $second ($validityDetail).\n"
        'Dans l’application Lopitalo, touchez « Je travaille dans un '
        'établissement », puis saisissez ce code et choisissez votre mot de '
        'passe.\n\n'
        'Pour vous reconnecter ensuite :\n'
        "- code de l'établissement : $establishmentCode\n"
        '- identifiant : $loginIdentifier\n'
        '- le mot de passe que vous aurez choisi.';
  }

  /// Le code en deux blocs de trois (« K7M », « 4QX »).
  (String, String) get halves => (code.substring(0, 3), code.substring(3));

  @override
  List<Object?> get props => [
    accountId,
    code,
    expiresAt,
    published,
    publicationError,
  ];

  /// Jamais de code dans un journal.
  @override
  bool get stringify => false;
}

/// Saisie de « Nouveau compte ».
class NewStaff extends Equatable {
  const NewStaff({
    required this.lastName,
    required this.firstName,
    required this.phone,
    required this.roleId,
    required this.unitIds,
    this.middleName = '',
  });

  final String lastName;

  /// Postnom, vide si la personne n'en a pas.
  final String middleName;
  final String firstName;
  final String? phone;
  final String roleId;
  final Set<String> unitIds;

  @override
  List<Object?> get props => [
    lastName,
    middleName,
    firstName,
    phone,
    roleId,
    unitIds,
  ];
}

/// Nouveau rôle et nouveaux services d'un compte existant.
class StaffAssignment extends Equatable {
  const StaffAssignment({
    required this.accountId,
    required this.roleId,
    required this.unitIds,
  });

  final String accountId;
  final String roleId;

  /// Aucun service : le compte voit tous les services.
  final Set<String> unitIds;

  @override
  List<Object?> get props => [accountId, roleId, unitIds];
}
