import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import '../bloc/settings_bloc.dart';

class SettingsFeedback extends StatelessWidget {
  const SettingsFeedback({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SettingsBloc, SettingsState>(
        buildWhen: (a, b) =>
            a.failure != b.failure || a.actionStatus != b.actionStatus,
        builder: (context, state) => Padding(
          padding: const EdgeInsets.all(AppDimens.space8),
          child: Text(
            state.failure?.message ??
                switch (state.actionStatus) {
                  LoadStatus.loading => 'Enregistrement…',
                  LoadStatus.success => 'Enregistré sur cet appareil.',
                  _ => '',
                },
            style: context.text.subtitle,
          ),
        ),
      );
}
