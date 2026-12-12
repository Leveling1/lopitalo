import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';

/// Construit un écran du plan des lits dès que ses données sont lues.
class WardBuilder extends StatelessWidget {
  const WardBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, WardPlan data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<WardBloc, WardState, WardPlan>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<WardBloc>().add(const WardRequested()),
        builder: builder,
      );
}
