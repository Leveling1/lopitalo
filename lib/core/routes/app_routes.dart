/// Chemins des écrans de l'application.
///
/// Toujours naviguer avec ces constantes (`context.go(AppRoutes.home)`),
/// jamais avec un chemin écrit à la main.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';

  // Accès
  static const String access = '/access';
  static const String join = '/access/join';
  static const String invite = '/access/invite';
  static const String activate = '/access/activate';
  static const String auth = '/auth';
  static const String pin = '/auth/pin';

  // Inscription d'un établissement
  static const String register = '/register';
  static const String registerVerify = '/register/verify';
  static const String registerDone = '/register/done';

  // Soins
  static const String home = '/home';
  static const String services = '/services';
  static const String settingsServices = '/settings/services';
  static const String ward = '/ward';
  static const String changeBed = '/ward/change-bed';
  static const String rooms = '/ward/rooms';
  static const String patients = '/patients';
  static const String patientFile = '/patients/file';
  static const String patientSearch = '/patients/search';
  static const String admission = '/patients/admission';
  static const String archives = '/patients/archives';
  static const String vitals = '/vitals';
  static const String vitalsNew = '/vitals/new';
  static const String vitalsChart = '/vitals/chart';
  static const String vitalsHistory = '/vitals/history';
  static const String handover = '/handover';
  static const String handoverTodo = '/handover/todo';
  static const String handoverThread = '/handover/thread';
  static const String handoverRelay = '/handover/relay';
  static const String lab = '/lab';
  static const String labRequest = '/lab/request';
  static const String labExams = '/lab/exams';
  static const String labEntry = '/lab/entry';
  static const String labResult = '/lab/result';
  static const String alerts = '/alerts';
  static const String alertReminder = '/alerts/reminder';
  static const String alertNew = '/alerts/new';
  static const String alertSettings = '/alerts/settings';

  // Établissement
  static const String users = '/users';
  static const String userDetail = '/users/detail';
  static const String userNew = '/users/new';
  static const String userActivation = '/users/activation';
  static const String audit = '/audit';
  static const String auditRecord = '/audit/record';
  static const String settings = '/settings';
  static const String settingsPriorities = '/settings/priorities';
  static const String settingsRole = '/settings/role';
  static const String settingsShifts = '/settings/shifts';
  static const String settingsSecurity = '/settings/security';
  static const String settingsDeviceLock = '/settings/device-lock';
  static const String settingsTextSize = '/settings/text-size';
  static const String settingsAbout = '/settings/about';

  // Synchronisation
  static const String sync = '/sync';
  static const String syncShare = '/sync/share';
  static const String syncScan = '/sync/scan';
  static const String syncExchange = '/sync/exchange';
  static const String syncConflict = '/sync/conflict';
}
