import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/settings/presentation/widgets/settings_builder.dart';

/// Un rôle : son nom et ce qu'il peut faire.
class SettingsRoleScreen extends StatefulWidget {
  const SettingsRoleScreen({super.key});

  @override
  State<SettingsRoleScreen> createState() => _SettingsRoleScreenState();
}

class _SettingsRoleScreenState extends State<SettingsRoleScreen> {
  List<bool>? _checked;

  @override
  Widget build(BuildContext context) {
    return SettingsBuilder(
      builder: (context, data) {
        final checked = _checked ??= [...data.rolePermissions];
        final count = checked.where((c) => c).length;
        return AppPage(
          topBar: AppTopBar(
            title: 'Rôle · ${data.roleName}',
            subtitle: data.roleAccounts,
            leading: TopBarLeading.back,
            actions: [
              AppIconButton(
                icon: AppIcons.moreVertical,
                label: 'Plus',
                onPressed: () {},
              ),
            ],
          ),
          footer: FormFooter(
            children: [
              AppButton(label: 'Enregistrer', onPressed: () => context.pop()),
            ],
          ),
          body: CenteredContent(
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.space16,
                    AppDimens.space16,
                    AppDimens.space16,
                    AppDimens.space0,
                  ),
                  child: AppField(
                    label: 'Nom du rôle',
                    child: AppInput(initialValue: data.roleName),
                  ),
                ),
                SectionHeader(
                  title: 'Peut',
                  meta: '$count sur ${data.permissions.length}',
                ),
                DividedColumn(
                  children: [
                    for (final (i, p) in data.permissions.indexed)
                      CheckRow(
                        label: p,
                        value: checked[i],
                        textStyle: context.text.tableCellBold,
                        onChanged: (v) => setState(() => checked[i] = v),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
