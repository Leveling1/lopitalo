import 'package:flutter/material.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import '../widgets/settings_builder.dart';
import '../widgets/settings_feedback.dart';

class SettingsRoleScreen extends StatelessWidget {
  const SettingsRoleScreen({super.key});
  @override
  Widget build(BuildContext context) => SettingsBuilder(
    builder: (context, data) => BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final role = state.roleDraft;
        return AppPage(
          topBar: const AppTopBar(
            title: 'Rôles et permissions',
            leading: TopBarLeading.back,
          ),
          footer: FormFooter(
            children: [
              AppButton(
                label: 'Ajouter un rôle',
                style: AppButtonStyle.secondary,
                onPressed: data.canManageUsers
                    ? () => context.read<SettingsBloc>().add(
                        const SettingsRoleEdited(
                          SettingsRole(id: '', name: '', permissions: {}),
                        ),
                      )
                    : null,
              ),
              AppButton(
                label: 'Enregistrer',
                isLoading: state.actionStatus == LoadStatus.loading,
                onPressed: data.canManageUsers && role != null && !role.isSystem
                    ? () => context.read<SettingsBloc>().add(
                        const SettingsRoleSaved(),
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
                AppDropdown(
                  label: 'Rôle',
                  value: role?.id ?? '',
                  options: [for (final r in data.roleItems) r.id],
                  optionLabel: (id) =>
                      data.roleItems.firstWhere((r) => r.id == id).name,
                  onChanged: (id) => context.read<SettingsBloc>().add(
                    SettingsRoleSelected(id),
                  ),
                ),
                if (role != null) ...[
                  if (role.isSystem)
                    Text(
                      'Le rôle système est protégé.',
                      style: context.text.subtitle,
                    ),
                  AppField(
                    label: 'Nom du rôle',
                    child: AppInput(
                      key: ValueKey(role.id),
                      initialValue: role.name,
                      look: role.isSystem
                          ? AppInputLook.readOnly
                          : AppInputLook.normal,
                      onChanged: (name) => context.read<SettingsBloc>().add(
                        SettingsRoleEdited(role.copyWith(name: name)),
                      ),
                    ),
                  ),
                  AppField(
                    label: 'Description',
                    child: AppInput(
                      key: ValueKey('description-${role.id}'),
                      initialValue: role.description,
                      look: role.isSystem
                          ? AppInputLook.readOnly
                          : AppInputLook.normal,
                      onChanged: (value) => context.read<SettingsBloc>().add(
                        SettingsRoleEdited(role.copyWith(description: value)),
                      ),
                    ),
                  ),
                  AppField(
                    label: 'Périmètre',
                    child: AppDropdown(
                      label: 'Périmètre',
                      value: role.scope,
                      options: role.isSystem
                          ? const []
                          : const [
                              RoleScopes.ownUnits,
                              RoleScopes.selectedUnits,
                              RoleScopes.establishment,
                            ],
                      optionLabel: (scope) => switch (scope) {
                        RoleScopes.establishment => "Tout l'établissement",
                        RoleScopes.selectedUnits => 'Unités sélectionnées',
                        _ => 'Unités de rattachement',
                      },
                      onChanged: (value) => context.read<SettingsBloc>().add(
                        SettingsRoleEdited(role.copyWith(scope: value)),
                      ),
                    ),
                  ),
                  for (final permission in Permissions.catalog)
                    CheckRow(
                      label: permission.label,
                      value: role.permissions.contains(permission.code),
                      onChanged: role.isSystem
                          ? null
                          : (value) => context.read<SettingsBloc>().add(
                              SettingsRolePermissionChanged(
                                permission.code,
                                value,
                              ),
                            ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}
