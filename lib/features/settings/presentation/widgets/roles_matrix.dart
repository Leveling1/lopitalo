import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/settings_bloc.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';

/// Grille rôles × permissions : tout l'établissement d'un coup d'œil.
class RolesMatrix extends StatelessWidget {
  const RolesMatrix({super.key, required this.data});

  final SettingsData data;

  @override
  Widget build(BuildContext context) => AppTable(
    columns: [
      const AppTableColumn('Permission', flex: 2),
      for (final r in data.roles) AppTableColumn(r, center: true),
    ],
    rows: [
      for (final (k, perm) in data.permissions.indexed)
        AppTableRow([
          AppTableText(perm, bold: true),
          for (final (index, on) in data.matrix[k].indexed)
            Center(
              child: AppCheckbox(
                value: on,
                onChanged:
                    data.canManageUsers && !data.roleItems[index].isSystem
                    ? (value) => context.read<SettingsBloc>().add(
                        SettingsMatrixPermissionChanged(
                          data.roleItems[index].id,
                          k,
                          value,
                        ),
                      )
                    : null,
              ),
            ),
        ]),
    ],
  );
}
