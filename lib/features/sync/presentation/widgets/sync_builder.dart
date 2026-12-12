import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';

/// Construit un écran de la synchronisation dès que ses données sont lues.
class SyncBuilder extends StatelessWidget {
  const SyncBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, SyncData data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<SyncBloc, SyncState, SyncData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<SyncBloc>().add(const SyncRequested()),
        builder: builder,
      );
}
