import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/widgets/layout/app_data_refresh.dart';
import '../bloc/application_refresh_cubit.dart';

class ApplicationRefreshBoundary extends StatelessWidget {
  const ApplicationRefreshBoundary({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<SessionCubit, bool>((c) => c.state != null);
    if (!signedIn) return child;
    return BlocBuilder<ApplicationRefreshCubit, ApplicationRefreshState>(
      builder: (context, state) => AppRefreshScope(
        refresh: context.read<ApplicationRefreshCubit>().refresh,
        busy: state.busy,
        message: state.message,
        child: child,
      ),
    );
  }
}
