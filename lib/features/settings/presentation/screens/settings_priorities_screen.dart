import 'package:flutter/material.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/settings_bloc.dart';
import '../widgets/settings_feedback.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/settings/presentation/widgets/alarm_levels.dart';
import 'package:lopitalo/features/settings/presentation/widgets/settings_builder.dart';

/// Priorités et délais d'alarme, réglés par chaque établissement.
class SettingsPrioritiesScreen extends StatelessWidget {
  const SettingsPrioritiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: 'Priorités et alarmes',
          subtitle: data.establishment,
          leading: TopBarLeading.back,
        ),
        footer: FormFooter(
          children: [
            BlocSelector<SettingsBloc, SettingsState, bool>(
              selector: (state) => state.actionStatus == LoadStatus.loading,
              builder: (context, busy) => AppButton(
                label: 'Enregistrer',
                isLoading: busy,
                onPressed: data.canManageSettings
                    ? () => context.read<SettingsBloc>().add(
                        const SettingsPrioritiesSaved(),
                      )
                    : null,
              ),
            ),
          ],
        ),
        body: CenteredContent(
          child: ListView(
            children: [
              const SettingsFeedback(),
              AlarmLevels(data: data),
            ],
          ),
        ),
      ),
    );
  }
}
