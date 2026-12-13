import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/session/session.dart';

/// Établissement auquel cet appareil est rattaché.
class EstablishmentRef extends Equatable {
  const EstablishmentRef({required this.name, required this.place});

  final String name;
  final String place;

  @override
  List<Object?> get props => [name, place];
}

/// Compte retrouvé avec un identifiant et un code d'activation.
class InvitedAccount extends Equatable {
  const InvitedAccount({
    required this.initials,
    required this.fullName,
    required this.roleLabel,
    required this.serviceName,
    required this.identifier,
    required this.inviteCode,
    this.establishment,
  });

  final String initials;
  final String fullName;
  final String roleLabel;
  final String serviceName;
  final String identifier;
  final String inviteCode;
  final EstablishmentRef? establishment;

  @override
  List<Object?> get props => [
    initials,
    fullName,
    roleLabel,
    serviceName,
    identifier,
    inviteCode,
    establishment,
  ];
}

class PasswordRule extends Equatable {
  const PasswordRule(this.label, {required this.met});

  final String label;
  final bool met;

  @override
  List<Object?> get props => [label, met];
}

/// Ce que les écrans d'accès affichent.
class AccessContext extends Equatable {
  const AccessContext({
    required this.establishment,
    required this.lastUser,
    required this.lastIdentifier,
    required this.passwordRules,
    this.invitedAccount,
  });

  /// `null` : cet appareil n'est rattaché à aucun établissement.
  final EstablishmentRef? establishment;

  /// Dernière personne connectée sur cet appareil (déverrouillage rapide).
  final Session? lastUser;

  /// Identifiant pré-rempli à la connexion (vide s'il n'y en a pas).
  final String lastIdentifier;
  final List<PasswordRule> passwordRules;

  /// Compte en cours d'activation, une fois le code vérifié.
  final InvitedAccount? invitedAccount;

  AccessContext withInvite(InvitedAccount? account) => AccessContext(
    establishment: establishment,
    lastUser: lastUser,
    lastIdentifier: lastIdentifier,
    passwordRules: passwordRules,
    invitedAccount: account,
  );

  AccessContext withRules(List<PasswordRule> rules) => AccessContext(
    establishment: establishment,
    lastUser: lastUser,
    lastIdentifier: lastIdentifier,
    passwordRules: rules,
    invitedAccount: invitedAccount,
  );

  @override
  List<Object?> get props => [
    establishment,
    lastUser,
    lastIdentifier,
    passwordRules,
    invitedAccount,
  ];
}
