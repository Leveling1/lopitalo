import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/core/routes/page_location.dart';

/// Construit un écran du plan des lits dès que ses données sont lues.
class WardBuilder extends StatefulWidget {
  const WardBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, WardPlan data) builder;

  @override
  State<WardBuilder> createState() => _WardBuilderState();
}

class _WardBuilderState extends State<WardBuilder> {
  String? _unit;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GoRouter.maybeOf(context) == null) return;
    final uri = context.pageUri;
    final unit = uri.queryParameters['unit'];
    if (uri.path == AppRoutes.services) {
      context.read<WardBloc>().add(
        WardAvailabilityFilterChanged(uri.queryParameters['filter'] == 'free'),
      );
    }
    if (unit != null && unit.isNotEmpty && _unit != unit) {
      _unit = unit;
      context.read<WardBloc>().add(WardServiceSelected(unit));
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<WardBloc, WardState>(
    listenWhen: (a, b) =>
        _unit != null &&
        a.serviceStatus != b.serviceStatus &&
        b.serviceStatus == LoadStatus.success,
    listener: (context, state) =>
        context.read<SessionCubit>().reflectService(state.data!.service),
    child: DataBuilder<WardBloc, WardState, WardPlan>(
      select: (s) => s.data,
      failed: (s) => s.failure != null && s.data == null,
      onRetry: (c) => c.read<WardBloc>().add(const WardRequested()),
      builder: widget.builder,
    ),
  );
}
