import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/features/patients/domain/entities/patient_scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/core/routes/page_location.dart';

/// Construit un écran des patients dès que ses données sont lues.
class PatientsBuilder extends StatefulWidget {
  const PatientsBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, PatientsData data) builder;

  @override
  State<PatientsBuilder> createState() => _PatientsBuilderState();
}

class _PatientsBuilderState extends State<PatientsBuilder> {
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
    if ((uri.path == AppRoutes.patients || uri.path == AppRoutes.archives) &&
        _location != uri.toString()) {
      _location = uri.toString();
      context.read<PatientsBloc>().add(
        PatientsRequested(
          scope: PatientScope(
            hospital:
                uri.path == AppRoutes.patients ||
                uri.queryParameters['scope'] == 'hospital',
            period: uri.queryParameters['period'] ?? '',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      DataBuilder<PatientsBloc, PatientsState, PatientsData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<PatientsBloc>().add(const PatientsRequested()),
        builder: widget.builder,
      );
}
