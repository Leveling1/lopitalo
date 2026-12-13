import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/core/routes/page_location.dart';

/// Construit un écran des alertes dès que ses données sont lues.
class AlertsBuilder extends StatefulWidget {
  const AlertsBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AlertsData data) builder;

  @override
  State<AlertsBuilder> createState() => _AlertsBuilderState();
}

class _AlertsBuilderState extends State<AlertsBuilder> {
  String? _location;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GoRouter.maybeOf(context) == null) return;
    if (ModalRoute.of(context)?.isCurrent == false) {
      _location = null;
      return;
    }
    final uri = context.pageUri;
    if (uri.path == AppRoutes.alerts && _location != uri.toString()) {
      _location = uri.toString();
      context.read<AlertsBloc>().add(
        AlertsRequested(hospital: uri.queryParameters['scope'] == 'hospital'),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      DataBuilder<AlertsBloc, AlertsState, AlertsData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<AlertsBloc>().add(const AlertsRequested()),
        builder: widget.builder,
      );
}
