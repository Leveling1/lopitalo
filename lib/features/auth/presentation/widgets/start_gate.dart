import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/app/splash/presentation/screens/splash_screen.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/widgets/feedback/app_loading.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/features/auth/domain/entities/start_point.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';

/// Écran de lancement : attend de savoir où commencer (appareil neuf,
/// connexion, verrou du téléphone ou session encore ouverte), puis y va.
class StartGate extends StatelessWidget {
  const StartGate({super.key});

  static Future<void> _ready(AuthBloc bloc) {
    if (bloc.state.start != null) return Future.value();
    return bloc.stream.firstWhere(
      (s) => s.start != null || s.startFailure != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) =>
          previous.startFailure != current.startFailure,
      builder: (context, state) {
        if (state.startFailure != null) {
          return AppPage(
            refreshable: false,
            body: AppErrorView(
              onRetry: () => bloc.add(const AuthStartRequested()),
            ),
          );
        }
        return SplashScreen(
          ready: _ready(bloc),
          onFinished: () {
            if (!context.mounted || bloc.state.startFailure != null) return;
            final state = bloc.state;
            final session = state.session;
            switch (state.start) {
              case StartPoint.home when session != null:
                context.read<SessionCubit>().open(session);
                context.go(AppRoutes.home);
              case StartPoint.unlock:
                context.go(AppRoutes.pin);
              case StartPoint.signIn:
                context.go(AppRoutes.auth);
              default:
                context.go(AppRoutes.onboarding);
            }
          },
        );
      },
    );
  }
}
