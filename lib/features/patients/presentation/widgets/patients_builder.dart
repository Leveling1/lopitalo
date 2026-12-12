import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';

/// Construit un écran des patients dès que ses données sont lues.
class PatientsBuilder extends StatelessWidget {
  const PatientsBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, PatientsData data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<PatientsBloc, PatientsState, PatientsData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<PatientsBloc>().add(const PatientsRequested()),
        builder: builder,
      );
}
