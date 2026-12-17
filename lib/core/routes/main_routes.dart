import 'package:lopitalo/features/settings/presentation/screens/settings_services_screen.dart';
import 'package:lopitalo/features/ward/presentation/screens/ward_services_screen.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_shifts_screen.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_security_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/animations/page/app_page_transitions.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/features/alerts/presentation/screens/alert_new_screen.dart';
import 'package:lopitalo/features/alerts/presentation/screens/alert_settings_screen.dart';
import 'package:lopitalo/features/alerts/presentation/screens/alerts_screen.dart';
import 'package:lopitalo/features/audit/presentation/screens/audit_record_screen.dart';
import 'package:lopitalo/features/audit/presentation/screens/audit_screen.dart';
import 'package:lopitalo/features/handover/presentation/screens/handover_screen.dart';
import 'package:lopitalo/features/handover/presentation/screens/handover_thread_screen.dart';
import 'package:lopitalo/features/handover/presentation/screens/relay_screen.dart';
import 'package:lopitalo/features/home/presentation/screens/home_screen.dart';
import 'package:lopitalo/features/lab/presentation/screens/lab_entry_screen.dart';
import 'package:lopitalo/features/lab/presentation/screens/lab_exams_screen.dart';
import 'package:lopitalo/features/lab/presentation/screens/lab_request_screen.dart';
import 'package:lopitalo/features/lab/presentation/screens/lab_result_screen.dart';
import 'package:lopitalo/features/lab/presentation/screens/lab_screen.dart';
import 'package:lopitalo/features/patients/presentation/screens/admission_screen.dart';
import 'package:lopitalo/features/patients/presentation/screens/archives_screen.dart';
import 'package:lopitalo/features/patients/presentation/screens/patient_file_screen.dart';
import 'package:lopitalo/features/patients/presentation/screens/patient_search_screen.dart';
import 'package:lopitalo/features/patients/presentation/screens/patients_screen.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_about_screen.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_priorities_screen.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_role_screen.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_screen.dart';
import 'package:lopitalo/features/settings/presentation/screens/settings_text_size_screen.dart';
import 'package:lopitalo/features/sync/presentation/screens/sync_conflict_screen.dart';
import 'package:lopitalo/features/sync/presentation/screens/sync_exchange_screen.dart';
import 'package:lopitalo/features/sync/presentation/screens/sync_screen.dart';
import 'package:lopitalo/features/sync/presentation/screens/sync_share_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/user_activation_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/user_detail_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/user_new_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/users_screen.dart';
import 'package:lopitalo/features/vitals/presentation/screens/vitals_history_screen.dart';
import 'package:lopitalo/features/vitals/presentation/screens/vitals_new_screen.dart';
import 'package:lopitalo/features/vitals/presentation/screens/vitals_screen.dart';
import 'package:lopitalo/features/ward/presentation/screens/change_bed_screen.dart';
import 'package:lopitalo/features/ward/presentation/screens/rooms_screen.dart';
import 'package:lopitalo/features/ward/presentation/screens/ward_screen.dart';

/// Écrans de l'application une fois connecté (dans [MainShell]).
///
/// Les écrans principaux apparaissent en fondu ; les écrans secondaires
/// glissent depuis la droite.
final List<RouteBase> mainRoutes = [
  _root(AppRoutes.home, const HomeScreen()),
  _root(AppRoutes.services, const WardServicesScreen()),
  _push(AppRoutes.ward, const WardScreen()),
  _push(AppRoutes.changeBed, const ChangeBedScreen()),
  _push(AppRoutes.rooms, const RoomsScreen()),
  _root(AppRoutes.patients, const PatientsScreen()),
  _push(AppRoutes.patientFile, const PatientFileScreen()),
  _push(AppRoutes.patientSearch, const PatientSearchScreen()),
  _push(AppRoutes.admission, const AdmissionScreen()),
  _push(AppRoutes.archives, const ArchivesScreen()),
  _push(AppRoutes.vitals, const VitalsScreen()),
  _push(AppRoutes.vitalsNew, const VitalsNewScreen()),
  _push(AppRoutes.vitalsHistory, const VitalsHistoryScreen()),
  _root(AppRoutes.handover, const HandoverScreen()),
  _push(AppRoutes.handoverThread, const HandoverThreadScreen()),
  _push(AppRoutes.handoverRelay, const RelayScreen()),
  _root(AppRoutes.lab, const LabScreen()),
  _push(AppRoutes.labRequest, const LabRequestScreen()),
  _push(AppRoutes.labExams, const LabExamsScreen()),
  _push(AppRoutes.labEntry, const LabEntryScreen()),
  _push(AppRoutes.labResult, const LabResultScreen()),
  _root(AppRoutes.alerts, const AlertsScreen()),
  _push(AppRoutes.alertNew, const AlertNewScreen()),
  _push(AppRoutes.alertSettings, const AlertSettingsScreen()),
  _root(AppRoutes.users, const UsersScreen()),
  _push(AppRoutes.userDetail, const UserDetailScreen()),
  _push(AppRoutes.userNew, const UserNewScreen()),
  _push(AppRoutes.userActivation, const UserActivationScreen()),
  _root(AppRoutes.audit, const AuditScreen()),
  _push(AppRoutes.auditRecord, const AuditRecordScreen()),
  _root(AppRoutes.sync, const SyncScreen()),
  _push(AppRoutes.syncShare, const SyncShareScreen()),
  _push(AppRoutes.syncExchange, const SyncExchangeScreen()),
  _push(AppRoutes.syncConflict, const SyncConflictScreen()),
  _root(AppRoutes.settings, const SettingsScreen()),
  _push(AppRoutes.settingsPriorities, const SettingsPrioritiesScreen()),
  _push(AppRoutes.settingsRole, const SettingsRoleScreen()),
  _push(AppRoutes.settingsTextSize, const SettingsTextSizeScreen()),
  _push(AppRoutes.settingsAbout, const SettingsAboutScreen()),
  _push(AppRoutes.settingsShifts, const SettingsShiftsScreen()),
  _push(AppRoutes.settingsServices, const SettingsServicesScreen()),
  _push(
    AppRoutes.settingsDeviceLock,
    const SettingsSecurityScreen(deviceLock: true),
  ),
];

GoRoute _root(String path, Widget screen) => GoRoute(
  path: path,
  pageBuilder: (context, state) => AppPageTransitions.fade(state, screen),
);

GoRoute _push(String path, Widget screen) => GoRoute(
  path: path,
  pageBuilder: (context, state) => AppPageTransitions.push(state, screen),
);
