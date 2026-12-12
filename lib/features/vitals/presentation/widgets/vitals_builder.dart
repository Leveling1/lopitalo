import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';

/// Construit un écran des signes vitaux dès que ses données sont lues.
class VitalsBuilder extends StatelessWidget {
  const VitalsBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, VitalsData data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<VitalsBloc, VitalsState, VitalsData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<VitalsBloc>().add(const VitalsRequested()),
        builder: builder,
      );
}
