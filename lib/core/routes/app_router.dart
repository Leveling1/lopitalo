import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/features/alerts/presentation/screens/alerts_screen.dart';
import 'package:lopitalo/features/audit/presentation/screens/audit_screen.dart';
import 'package:lopitalo/features/auth/presentation/screens/auth_screen.dart';
import 'package:lopitalo/features/handover/presentation/screens/handover_screen.dart';
import 'package:lopitalo/features/home/presentation/screens/home_screen.dart';
import 'package:lopitalo/features/lab/presentation/screens/lab_screen.dart';
import 'package:lopitalo/features/patients/presentation/screens/patients_screen.dart';
import 'package:lopitalo/features/splash/presentation/screens/splash_screen.dart';
import 'package:lopitalo/features/sync/presentation/screens/sync_screen.dart';
import 'package:lopitalo/features/users/presentation/screens/users_screen.dart';
import 'package:lopitalo/features/vitals/presentation/screens/vitals_screen.dart';
import 'package:lopitalo/features/ward/presentation/screens/ward_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

class AppRouter {
  GoRouter get router => _routes;

  final _routes = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => SplashScreen(
          // Tant que `auth` ne gère pas la session, on va toujours vers la
          // connexion. Ensuite : `home` si une session valide existe.
          onFinished: () => context.go(AppRoutes.auth),
        ),
      ),
      // Écrans atteints depuis le splash : ils apparaissent en fondu.
      GoRoute(
        path: AppRoutes.auth,
        pageBuilder: (context, state) => _fadePage(state, const AuthScreen()),
      ),
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) => _fadePage(state, const HomeScreen()),
      ),
      GoRoute(
        path: AppRoutes.sync,
        builder: (context, state) => const SyncScreen(),
      ),
      GoRoute(
        path: AppRoutes.users,
        builder: (context, state) => const UsersScreen(),
      ),
      GoRoute(
        path: AppRoutes.ward,
        builder: (context, state) => const WardScreen(),
      ),
      GoRoute(
        path: AppRoutes.patients,
        builder: (context, state) => const PatientsScreen(),
      ),
      GoRoute(
        path: AppRoutes.vitals,
        builder: (context, state) => const VitalsScreen(),
      ),
      GoRoute(
        path: AppRoutes.handover,
        builder: (context, state) => const HandoverScreen(),
      ),
      GoRoute(
        path: AppRoutes.lab,
        builder: (context, state) => const LabScreen(),
      ),
      GoRoute(
        path: AppRoutes.alerts,
        builder: (context, state) => const AlertsScreen(),
      ),
      GoRoute(
        path: AppRoutes.audit,
        builder: (context, state) => const AuditScreen(),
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
