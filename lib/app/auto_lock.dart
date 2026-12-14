import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';

/// Observe le cycle de vie pour actualiser la session au retour dans l’appli.
/// La session reste ouverte en arrière-plan, sans expiration automatique.
class AutoLock extends StatefulWidget {
  const AutoLock({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  State<AutoLock> createState() => _AutoLockState();
}

class _AutoLockState extends State<AutoLock> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    final session = context.read<SessionCubit>();
    if (state == AppLifecycleState.paused) {
      await session.paused();
    } else if (state == AppLifecycleState.resumed) {
      if (await session.resumed()) widget.router.go(AppRoutes.pin);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
