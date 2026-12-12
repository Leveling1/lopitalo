import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';

/// Construit un écran du laboratoire dès que ses données sont lues.
class LabBuilder extends StatelessWidget {
  const LabBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, LabData data) builder;

  @override
  Widget build(BuildContext context) => DataBuilder<LabBloc, LabState, LabData>(
    select: (s) => s.data,
    failed: (s) => s.failure != null && s.data == null,
    onRetry: (c) => c.read<LabBloc>().add(const LabRequested()),
    builder: builder,
  );
}
