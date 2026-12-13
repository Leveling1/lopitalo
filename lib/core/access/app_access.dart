// Dart pur : règles d'accès de l'interface, rassemblées ici.
//
// Les use cases restent les seuls juges (docs/securite.md §5) : ces règles
// servent à ne montrer que ce que la personne peut faire. Elles lisent les
// permissions, jamais le nom d'un rôle, propre à chaque établissement.

import '../enums/enums.dart';
import '../routes/app_routes.dart';
import 'permissions.dart';

/// Une action de l'interface et les permissions qui l'autorisent (une seule
/// suffit), alignées sur les use cases.
enum AppAction {
  readPatients({Permissions.patientRead}),
  admitPatient({Permissions.patientAdmit}),
  recordVitals({Permissions.vitalsWrite}),
  writeCare({Permissions.careWrite}),
  writeNotes({Permissions.notesWrite}),

  /// Écrire une transmission ou une tâche.
  writeHandover({Permissions.careWrite, Permissions.notesWrite}),

  /// Marquer un patient, un lit ou une alerte comme vu.
  markSeen({Permissions.vitalsWrite, Permissions.careWrite}),

  /// Rendre un lit disponible.
  freeBed({Permissions.patientAdmit, Permissions.organizationManage}),
  readLab({
    Permissions.labRead,
    Permissions.labResultWrite,
    Permissions.labRequest,
  }),
  requestExam({Permissions.labRequest}),
  enterLabResult({Permissions.labResultWrite}),
  readAlerts({Permissions.patientRead, Permissions.labRead}),
  manageAlarms({Permissions.alarmsManage}),
  readAudit({Permissions.auditRead}),
  manageStaff({Permissions.usersManage}),
  manageDevices({Permissions.devicesManage}),
  manageOrganization({Permissions.organizationManage}),
  manageSettings({Permissions.settingsManage});

  const AppAction(this.anyOf);

  /// Permissions dont une seule suffit.
  final Set<String> anyOf;
}

/// Ce que la personne connectée peut faire, vu par l'interface.
class AppAccess {
  const AppAccess({
    this.permissions = const {},
    this.wholeEstablishment = false,
  });

  /// Personne connectée, ou aucun droit.
  static const none = AppAccess();

  final Set<String> permissions;

  /// Un de ses rôles couvre tout l'établissement.
  final bool wholeEstablishment;

  bool can(String permission) => permissions.contains(permission);

  bool allows(AppAction action) => action.anyOf.any(permissions.contains);

  /// L'écran [path] (sans paramètres) peut s'ouvrir.
  bool allowsRoute(String path) {
    final action = AccessRules.routes[path];
    return action == null || allows(action);
  }

  /// Accueil et navigation adaptés aux droits.
  WorkspaceKind get workspace => AccessRules.workspaceFor(this);
}

/// Règles partagées par la navigation, le routeur et les accueils.
abstract final class AccessRules {
  /// Action nécessaire pour ouvrir chaque écran. Un écran absent est ouvert à
  /// toute personne connectée (accueil, réglages personnels, synchronisation).
  static const routes = <String, AppAction>{
    AppRoutes.services: AppAction.readPatients,
    AppRoutes.ward: AppAction.readPatients,
    AppRoutes.changeBed: AppAction.admitPatient,
    AppRoutes.rooms: AppAction.manageOrganization,
    AppRoutes.settingsServices: AppAction.manageOrganization,
    AppRoutes.patients: AppAction.readPatients,
    AppRoutes.patientFile: AppAction.readPatients,
    AppRoutes.patientSearch: AppAction.readPatients,
    AppRoutes.admission: AppAction.admitPatient,
    AppRoutes.archives: AppAction.readPatients,
    AppRoutes.vitals: AppAction.readPatients,
    AppRoutes.vitalsNew: AppAction.recordVitals,
    AppRoutes.vitalsChart: AppAction.readPatients,
    AppRoutes.vitalsHistory: AppAction.readPatients,
    AppRoutes.handover: AppAction.readPatients,
    AppRoutes.handoverTodo: AppAction.readPatients,
    AppRoutes.handoverThread: AppAction.readPatients,
    AppRoutes.handoverRelay: AppAction.readPatients,
    AppRoutes.lab: AppAction.readLab,
    AppRoutes.labRequest: AppAction.requestExam,
    AppRoutes.labExams: AppAction.readLab,
    AppRoutes.labEntry: AppAction.enterLabResult,
    AppRoutes.labResult: AppAction.readLab,
    AppRoutes.alerts: AppAction.readAlerts,
    AppRoutes.alertReminder: AppAction.readAlerts,
    AppRoutes.alertNew: AppAction.writeCare,
    AppRoutes.alertSettings: AppAction.readAlerts,
    AppRoutes.users: AppAction.manageStaff,
    AppRoutes.userDetail: AppAction.manageStaff,
    AppRoutes.userNew: AppAction.manageStaff,
    AppRoutes.userActivation: AppAction.manageStaff,
    AppRoutes.audit: AppAction.readAudit,
    AppRoutes.auditRecord: AppAction.readAudit,
  };

  /// Espace de travail : laboratoire pour qui saisit les résultats sans
  /// admettre (ou sans voir les patients), direction pour qui gère le
  /// personnel de tout l'établissement, soins sinon.
  static WorkspaceKind workspaceFor(AppAccess access) {
    final labOnly =
        !access.can(Permissions.patientRead) &&
        access.allows(AppAction.readLab);
    if (labOnly ||
        (access.can(Permissions.labResultWrite) &&
            !access.can(Permissions.patientAdmit))) {
      return WorkspaceKind.lab;
    }
    if (access.wholeEstablishment && access.can(Permissions.usersManage)) {
      return WorkspaceKind.direction;
    }
    return WorkspaceKind.care;
  }
}
