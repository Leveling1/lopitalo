import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/data/tone_swatch.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';

class AlarmLevels extends StatelessWidget {
  const AlarmLevels({super.key, required this.data, this.compact = false});
  final SettingsData data;
  final bool compact;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SettingsBloc, SettingsState>(
        buildWhen: (a, b) => a.priorityDrafts != b.priorityDrafts,
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(title: 'Priorités et alarmes'),
            for (final saved in data.levels)
              Padding(
                padding: const EdgeInsets.all(AppDimens.space8),
                child: PriorityEditor(
                  level: state.priorityDrafts[saved.id] ?? saved,
                  enabled: data.canManageSettings,
                ),
              ),
          ],
        ),
      );
}

class PriorityEditor extends StatelessWidget {
  const PriorityEditor({super.key, required this.level, required this.enabled});
  final AlarmLevel level;
  final bool enabled;
  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ToneSwatch(tone: level.tone),
        AppField(
          label: 'Nom du niveau',
          child: AppInput(
            key: ValueKey(level.id),
            initialValue: level.label,
            look: enabled ? AppInputLook.normal : AppInputLook.readOnly,
            onChanged: (value) => context.read<SettingsBloc>().add(
              SettingsPriorityFieldChanged(level.id, name: value),
            ),
          ),
        ),
        AppField(
          label: 'Couleur',
          child: AppDropdown(
            label: 'Couleur',
            value: level.tone.name,
            options: enabled ? const ['standard', 'watch', 'urgent'] : const [],
            optionLabel: (tone) => switch (tone) {
              'urgent' => 'Rouge',
              'watch' => 'Jaune',
              _ => 'Gris',
            },
            onChanged: (value) => context.read<SettingsBloc>().add(
              SettingsPriorityFieldChanged(level.id, tone: value),
            ),
          ),
        ),
        AppField(
          label: 'Alarme si non vu depuis (minutes, vide : aucune)',
          child: AppInput(
            key: ValueKey('delay-${level.id}'),
            initialValue: level.delayMinutes?.toString() ?? '',
            keyboardType: TextInputType.number,
            look: enabled ? AppInputLook.normal : AppInputLook.readOnly,
            onChanged: (value) => context.read<SettingsBloc>().add(
              SettingsPriorityFieldChanged(level.id, delay: value),
            ),
          ),
        ),
      ],
    ),
  );
}
