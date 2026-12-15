import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import '../bloc/settings_bloc.dart';
import '../widgets/settings_builder.dart';
import '../widgets/settings_feedback.dart';
import '../widgets/settings_service_sheet.dart';

class SettingsServicesScreen extends StatelessWidget {
  const SettingsServicesScreen({super.key});

  @override
  Widget build(BuildContext context) => SettingsBuilder(
    builder: (context, data) => AppPage(
      topBar: const AppTopBar(title: 'Services', leading: TopBarLeading.back),
      footer: FormFooter(
        children: [
          AccessGate(
            action: AppAction.manageOrganization,
            child: BlocBuilder<SettingsBloc, SettingsState>(
              buildWhen: (a, b) => a.actionStatus != b.actionStatus,
              builder: (context, state) => AppButton(
                label: 'Ajouter un service',
                isLoading: state.actionStatus == LoadStatus.loading,
                icon: AppIcons.add,
                onPressed: state.actionStatus == LoadStatus.loading
                    ? null
                    : () => SettingsServiceSheet.open(context),
              ),
            ),
          ),
        ],
      ),
      body: CenteredContent(
        child: ListView.builder(
          padding: const EdgeInsets.all(AppDimens.space16),
          itemCount: data.services.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) return const SettingsFeedback();
            final service = data.services[index - 1];
            return ListRow(
              leading: const AppIcon(AppIcons.hospital),
              title: service.name,
              subtitle: service.kindLabel,
              chevron: true,
              onTap: context.allows(AppAction.manageOrganization)
                  ? () => SettingsServiceSheet.open(context, service: service)
                  : null,
            );
          },
        ),
      ),
    ),
  );
}
