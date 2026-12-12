import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';

/// Ouvre la session et l'accueil dès que la connexion réussit.
class SignInListener extends StatelessWidget {
  const SignInListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (a, b) =>
          a.signInStatus != b.signInStatus || a.session != b.session,
      listener: (context, state) {
        final session = state.session;
        if (state.signInStatus == LoadStatus.success && session != null) {
          context.read<SessionCubit>().open(session);
          context.go(AppRoutes.home);
        }
      },
      child: child,
    );
  }
}
