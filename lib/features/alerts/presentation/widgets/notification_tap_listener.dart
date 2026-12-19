import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/navigation/app_navigation.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import '../../domain/entities/notification_target.dart';
import '../bloc/notification_taps_cubit.dart';

/// Ouvre l'écran d'une notification touchée, dès qu'une session est ouverte.
///
/// Passe toujours par l'accueil : le retour y ramène, et aucune saisie en
/// cours ne reste ouverte sous le dossier d'un autre patient.
class NotificationTapListener extends StatefulWidget {
  const NotificationTapListener({
    super.key,
    required this.router,
    required this.child,
  });

  final GoRouter router;
  final Widget child;

  @override
  State<NotificationTapListener> createState() =>
      _NotificationTapListenerState();
}

class _NotificationTapListenerState extends State<NotificationTapListener> {
  /// Connexion et inscription : ces écrans mènent eux-mêmes à l'accueil.
  static const _entry = {
    AppRoutes.onboarding,
    AppRoutes.access,
    AppRoutes.auth,
    AppRoutes.register,
  };

  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_schedule);
    _schedule();
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_schedule);
    super.dispose();
  }

  /// Après l'image en cours : la navigation précédente est alors terminée.
  void _schedule() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _advance())
      ..ensureVisualUpdate();
  }

  void _advance() {
    if (!mounted) return;
    final taps = context.read<NotificationTapsCubit>();
    if (taps.state.pending == null ||
        context.read<SessionCubit>().state == null ||
        widget.router.routerDelegate.currentConfiguration.isEmpty) {
      return;
    }
    final path = widget.router.state.uri.path;
    if (path == AppRoutes.home) {
      taps.open();
    } else if (path != AppRoutes.splash &&
        !_entry.contains(AppNavigation.selectedFor(path))) {
      widget.router.go(AppRoutes.home);
    }
  }

  void _show(BuildContext context, NotificationTapsState state) {
    switch (state.ready!) {
      case NotificationTargetKind.patient:
        widget.router.push(AppRoutes.patientFile);
      case NotificationTargetKind.patients:
        widget.router.go(AppRoutes.patients);
    }
    context.read<NotificationTapsCubit>().shown();
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<SessionCubit, Session?>(
        listenWhen: (before, after) => before == null && after != null,
        listener: (_, _) => _schedule(),
      ),
      BlocListener<NotificationTapsCubit, NotificationTapsState>(
        listenWhen: (before, after) => after.pending != null,
        listener: (_, _) => _schedule(),
      ),
      BlocListener<NotificationTapsCubit, NotificationTapsState>(
        listenWhen: (before, after) => after.ready != null,
        listener: _show,
      ),
    ],
    child: widget.child,
  );
}
