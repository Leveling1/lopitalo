import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/navigation/app_navigation.dart';
import 'package:lopitalo/core/routes/main_routes.dart';
import 'package:lopitalo/core/routes/main_shell.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/animations/page/app_page_transitions.dart';
import 'package:lopitalo/features/sync/presentation/screens/sync_scan_screen.dart';
import 'package:lopitalo/features/alerts/presentation/screens/alert_reminder_screen.dart';
import 'package:lopitalo/features/auth/presentation/screens/access_choice_screen.dart';
import 'package:lopitalo/features/auth/presentation/screens/activate_account_screen.dart';
import 'package:lopitalo/features/auth/presentation/screens/auth_screen.dart';
import 'package:lopitalo/features/auth/presentation/screens/invite_code_screen.dart';
import 'package:lopitalo/features/auth/presentation/screens/join_screen.dart';
import 'package:lopitalo/features/auth/presentation/screens/pin_screen.dart';
import 'package:lopitalo/features/establishment/presentation/screens/register_done_screen.dart';
import 'package:lopitalo/features/establishment/presentation/screens/register_screen.dart';
import 'package:lopitalo/features/establishment/presentation/screens/register_verify_screen.dart';
import 'package:lopitalo/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:lopitalo/app/splash/presentation/screens/splash_screen.dart';
import 'package:lopitalo/features/auth/presentation/widgets/start_gate.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

class AppRouter {
  GoRouter get router => _routes;

  final _routes = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    // Les écrans de l'application demandent une session ouverte.
    redirect: (context, state) {
      // « / » est l'écran de lancement, pas l'accueil.
      final path = state.uri.path;
      if (path == AppRoutes.syncScan) return null;
      final inside =
          path != AppRoutes.splash &&
          AppNavigation.roots.contains(AppNavigation.selectedFor(path));
      final session = context.read<SessionCubit>().state;
      if (session == null) return inside ? AppRoutes.auth : null;
      // Écran interdit par les droits (lien direct, notification…) : accueil.
      return session.access.allowsRoute(path) ? null : AppRoutes.home;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        // Appareil neuf, connexion, verrou ou session encore ouverte.
        builder: (context, state) => const StartGate(),
      ),
      // Écrans atteints depuis le splash : ils apparaissent en fondu.
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (context, state) =>
            _fadePage(state, const OnboardingScreen()),
      ),
      GoRoute(
        path: AppRoutes.access,
        pageBuilder: (context, state) =>
            _fadePage(state, const AccessChoiceScreen()),
      ),
      GoRoute(
        path: AppRoutes.join,
        pageBuilder: (context, state) =>
            AppPageTransitions.push(state, const JoinScreen()),
      ),
      GoRoute(
        path: AppRoutes.invite,
        pageBuilder: (context, state) => AppPageTransitions.push(
          state,
          InviteCodeScreen(
            initialCode: state.extra is String ? state.extra! as String : '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.activate,
        pageBuilder: (context, state) =>
            AppPageTransitions.push(state, const ActivateAccountScreen()),
      ),
      GoRoute(
        path: AppRoutes.auth,
        pageBuilder: (context, state) => _fadePage(state, const AuthScreen()),
      ),
      GoRoute(
        path: AppRoutes.register,
        pageBuilder: (context, state) =>
            AppPageTransitions.push(state, const RegisterScreen()),
      ),
      GoRoute(
        path: AppRoutes.registerVerify,
        pageBuilder: (context, state) =>
            AppPageTransitions.push(state, const RegisterVerifyScreen()),
      ),
      GoRoute(
        path: AppRoutes.registerDone,
        pageBuilder: (context, state) =>
            _fadePage(state, const RegisterDoneScreen()),
      ),
      GoRoute(
        path: AppRoutes.pin,
        pageBuilder: (context, state) => _fadePage(state, const PinScreen()),
      ),
      // Rappel d'examen urgent : plein écran, par-dessus la navigation.
      GoRoute(
        path: AppRoutes.alertReminder,
        pageBuilder: (context, state) =>
            AppPageTransitions.push(state, const AlertReminderScreen()),
      ),
      // Scanner : plein écran caméra, par-dessus la navigation.
      GoRoute(
        path: AppRoutes.syncScan,
        pageBuilder: (context, state) =>
            AppPageTransitions.push(state, const SyncScanScreen()),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) =>
            MainShell(location: state.uri.path, child: child),
        routes: mainRoutes,
      ),
    ],
  );
}

/// Page qui apparaît en fondu, dans la continuité de l'écran de démarrage.
/// Sans fondu si le téléphone demande de réduire les animations.
CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: SplashScreen.fadeOut,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        MediaQuery.disableAnimationsOf(context)
        ? child
        : FadeTransition(opacity: animation, child: child),
  );
}
