import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';

/// Construit un écran des paramètres dès que ses données sont lues.
class SettingsBuilder extends StatelessWidget {
  const SettingsBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, SettingsData data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<SettingsBloc, SettingsState, SettingsData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<SettingsBloc>().add(const SettingsRequested()),
        builder: builder,
      );
}
