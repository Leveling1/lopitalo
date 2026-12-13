import 'package:equatable/equatable.dart';

import '../access/app_access.dart';
import '../enums/enums.dart';

/// Personne connectée et espace de travail ouvert.
///
/// Partagé par toutes les features (navigation, accueil, compte). Les rôles et
/// les services viennent des réglages de l'établissement : rien n'est écrit en
/// dur ici.
class Session extends Equatable {
  const Session({
    required this.workspace,
    required this.initials,
    required this.fullName,
    required this.roleLabel,
    required this.serviceName,
    required this.establishmentName,
    this.serviceOptions = const [],
    this.alertCount = 0,
    this.queueCount = 0,
    this.syncStatus = '',
    this.access = AppAccess.none,
  });

  final WorkspaceKind workspace;
  final String initials;
  final String fullName;
  final String roleLabel;
  final String serviceName;
  final String establishmentName;

  /// Services que la personne peut afficher (feuille « Compte »).
  final List<String> serviceOptions;

  /// Alertes non lues, affichées dans la navigation.
  final int alertCount;

  /// Demandes en attente au laboratoire, affichées dans la navigation.
  final int queueCount;

  /// Dernier état de la synchronisation (« Hors ligne · à jour il y a 2 min »).
  final String syncStatus;

  /// Ce que la personne peut faire : menu, écrans et boutons
  /// (`core/access/app_access.dart`).
  final AppAccess access;

  /// La personne peut faire [action].
  bool allows(AppAction action) => access.allows(action);

  /// Même session, avec un autre service affiché.
  Session withService(String service) => Session(
    workspace: workspace,
    initials: initials,
    fullName: fullName,
    roleLabel: roleLabel,
    serviceName: service,
    establishmentName: establishmentName,
    serviceOptions: serviceOptions,
    alertCount: alertCount,
    queueCount: queueCount,
    syncStatus: syncStatus,
    access: access,
  );

  @override
  List<Object?> get props => [
    workspace,
    initials,
    fullName,
    roleLabel,
    serviceName,
    establishmentName,
    serviceOptions,
    alertCount,
    queueCount,
    syncStatus,
    access.permissions,
    access.wholeEstablishment,
  ];
}
