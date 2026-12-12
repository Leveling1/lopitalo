import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';

/// Construit un écran des transmissions dès que ses données sont lues.
class HandoverBuilder extends StatelessWidget {
  const HandoverBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, HandoverData data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<HandoverBloc, HandoverState, HandoverData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<HandoverBloc>().add(const HandoverRequested()),
        builder: builder,
      );
}
