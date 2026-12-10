/// Chemins des écrans de l'application.
///
/// Toujours naviguer avec ces constantes (`context.go(AppRoutes.home)`),
/// jamais avec un chemin écrit à la main.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String auth = '/auth';
  static const String home = '/home';
  static const String sync = '/sync';
  static const String users = '/users';
  static const String ward = '/ward';
  static const String patients = '/patients';
  static const String vitals = '/vitals';
  static const String handover = '/handover';
  static const String lab = '/lab';
  static const String alerts = '/alerts';
  static const String audit = '/audit';
}
