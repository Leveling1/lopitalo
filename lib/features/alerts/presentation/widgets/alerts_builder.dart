import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';

/// Construit un écran des alertes dès que ses données sont lues.
class AlertsBuilder extends StatelessWidget {
  const AlertsBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AlertsData data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<AlertsBloc, AlertsState, AlertsData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<AlertsBloc>().add(const AlertsRequested()),
        builder: builder,
      );
}
