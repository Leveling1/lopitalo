import 'package:flutter/material.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/alerts_builder.dart';

/// Réglages des alertes : l'examen urgent ne peut pas être coupé.
class AlertSettingsScreen extends StatelessWidget {
  const AlertSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertsBuilder(
      builder: (context, data) => AppPage(
        topBar: const AppTopBar(
          title: 'Réglages des alertes',
          leading: TopBarLeading.back,
        ),
        body: CenteredContent(
          child: ListView(
            children: [
              const SectionHeader(title: 'Me prévenir pour'),
              _Switches(settings: data.settings),
              const SectionHeader(title: 'Son et vibration'),
              _Switches(settings: data.soundSettings),
            ],
          ),
        ),
      ),
    );
  }
}

class _Switches extends StatelessWidget {
  const _Switches({required this.settings});

  final List<AlertSetting> settings;

  @override
  Widget build(BuildContext context) => DividedColumn(
    children: [
      for (final s in settings)
        SwitchRow(
          title: s.label,
          subtitle: s.detail,
          value: s.value,
          locked: s.locked,
          onChanged: s.locked || s.id.isEmpty
              ? null
              : (_) => context.read<AlertsBloc>().add(AlertRuleToggled(s)),
        ),
    ],
  );
}
