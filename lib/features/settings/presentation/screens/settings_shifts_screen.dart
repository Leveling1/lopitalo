import 'package:flutter/material.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import '../widgets/settings_builder.dart';
import '../widgets/settings_feedback.dart';

class SettingsShiftsScreen extends StatelessWidget {
  const SettingsShiftsScreen({super.key});
  @override
  Widget build(BuildContext context) => SettingsBuilder(
    builder: (context, data) => BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) => AppPage(
        topBar: const AppTopBar(
          title: 'Heures de garde',
          leading: TopBarLeading.back,
        ),
        footer: FormFooter(
          children: [
            AppButton(
              label: 'Enregistrer',
              isLoading: state.actionStatus == LoadStatus.loading,
              onPressed: data.canManageSettings
                  ? () => context.read<SettingsBloc>().add(
                      const SettingsShiftsSaved(),
                    )
                  : null,
            ),
          ],
        ),
        body: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.all(AppDimens.space16),
            children: [
              const SettingsFeedback(),
              AppField(
                label: 'Début de la garde de jour',
                child: AppDropdown(
                  label: 'Garde de jour',
                  value: '${state.dayHour ?? data.dayShiftHour}',
                  options: data.canManageSettings
                      ? SettingsData.hours
                      : const [],
                  optionLabel: (hour) => '$hour h',
                  onChanged: (hour) => context.read<SettingsBloc>().add(
                    SettingsShiftHourChanged(hour, day: true),
                  ),
                ),
              ),
              AppField(
                label: 'Début de la garde de nuit',
                child: AppDropdown(
                  label: 'Garde de nuit',
                  value: '${state.nightHour ?? data.nightShiftHour}',
                  options: data.canManageSettings
                      ? SettingsData.hours
                      : const [],
                  optionLabel: (hour) => '$hour h',
                  onChanged: (hour) => context.read<SettingsBloc>().add(
                    SettingsShiftHourChanged(hour, day: false),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
