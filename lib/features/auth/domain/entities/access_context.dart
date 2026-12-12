import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/session/session.dart';

/// Établissement auquel le téléphone est rattaché.
class EstablishmentRef extends Equatable {
  const EstablishmentRef({required this.name, required this.place});

  final String name;

  /// Ville et pays (« Kinshasa · RDC »).
  final String place;

  @override
  List<Object?> get props => [name, place];
}

/// Compte créé par un administrateur, retrouvé avec un code d'invitation.
class InvitedAccount extends Equatable {
  const InvitedAccount({
    required this.initials,
    required this.fullName,
    required this.roleLabel,
    required this.serviceName,
    required this.identifier,
    required this.inviteCode,
  });

  final String initials;
  final String fullName;
  final String roleLabel;
  final String serviceName;
  final String identifier;

  /// Caractères déjà saisis du code (6 au total).
  final String inviteCode;

  @override
  List<Object?> get props => [
    initials,
    fullName,
    roleLabel,
    serviceName,
    identifier,
    inviteCode,
  ];
}

/// Règle du mot de passe, cochée quand elle est respectée.
class PasswordRule extends Equatable {
  const PasswordRule(this.label, {required this.met});

  final String label;
  final bool met;

  @override
  List<Object?> get props => [label, met];
}

/// Données des écrans d'accès : établissement, compte invité, dernier
/// utilisateur du téléphone.
class AccessContext extends Equatable {
  const AccessContext({
    required this.establishment,
    required this.invitedAccount,
    required this.passwordRules,
    required this.lastUser,
    required this.phoneIdentifier,
    required this.desktopIdentifier,
  });

  final EstablishmentRef establishment;
  final InvitedAccount invitedAccount;
  final List<PasswordRule> passwordRules;

  /// Personne qui déverrouille avec son code PIN.
  final Session lastUser;

  /// Identifiant pré-rempli à la connexion (téléphone, ordinateur).
  final String phoneIdentifier;
  final String desktopIdentifier;

  @override
  List<Object?> get props => [
    establishment,
    invitedAccount,
    passwordRules,
    lastUser,
    phoneIdentifier,
    desktopIdentifier,
  ];
}
