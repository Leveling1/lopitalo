import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';

/// Données fictives des écrans d'accès.
abstract final class AuthFixtures {
  static const _establishment = 'Hôpital Bonne Espérance';

  static const care = Session(
    workspace: WorkspaceKind.care,
    initials: 'GM',
    fullName: 'Mbuyi Grâce',
    roleLabel: 'Infirmière',
    serviceName: 'Chirurgie',
    establishmentName: _establishment,
    syncStatus: 'Hors ligne · à jour il y a 2 min',
    serviceOptions: ['Chirurgie', 'Médecine interne'],
    alertCount: 3,
  );

  static const lab = Session(
    workspace: WorkspaceKind.lab,
    initials: 'TS',
    fullName: 'Tshibola Sarah',
    roleLabel: 'Laborantine',
    serviceName: 'Laboratoire',
    establishmentName: _establishment,
    syncStatus: 'Hors ligne · à jour il y a 2 min',
    serviceOptions: ['Laboratoire'],
    alertCount: 3,
    queueCount: 9,
  );

  static const direction = Session(
    workspace: WorkspaceKind.direction,
    initials: 'MK',
    fullName: 'Dr Kalala Michel',
    roleLabel: 'Administrateur',
    serviceName: 'Direction',
    establishmentName: _establishment,
    syncStatus: 'Hors ligne · à jour il y a 2 min',
    serviceOptions: ['Chirurgie', 'Médecine interne', 'Pédiatrie', 'Maternité'],
    alertCount: 3,
  );

  /// Comptes de démonstration, par identifiant.
  static const accounts = {
    'g.mbuyi': care,
    't.tshibola': lab,
    'm.kalala': direction,
  };

  static const data = AccessContext(
    establishment: EstablishmentRef(
      name: _establishment,
      place: 'Kinshasa · RDC',
    ),
    invitedAccount: InvitedAccount(
      initials: 'GM',
      fullName: 'Mbuyi Grâce',
      roleLabel: 'Infirmière',
      serviceName: 'Chirurgie',
      identifier: 'g.mbuyi',
      inviteCode: 'K7Q4M',
    ),
    passwordRules: [
      PasswordRule('Au moins 8 caractères', met: true),
      PasswordRule('Au moins un chiffre', met: true),
      PasswordRule("Différent de l'identifiant", met: false),
    ],
    lastUser: care,
    phoneIdentifier: 'g.mbuyi',
    desktopIdentifier: 'm.kalala',
  );
}
