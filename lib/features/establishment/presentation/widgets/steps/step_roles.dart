import '../registration_editor.dart';
import 'package:lopitalo/core/widgets/buttons/edit_delete_actions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/establishment_bloc.dart';
import '../../../domain/usecases/edit_registration.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/add_link.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Étape 4 sur téléphone : les rôles proposés et leurs droits principaux.
class StepRoles extends StatelessWidget {
  const StepRoles({super.key, required this.data});

  final RegistrationDraft data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DividedColumn(
          children: [
            for (final (index, role) in data.roles.indexed)
              ListRow(
                trailing: EditDeleteActions(
                  name: role.name,
                  onEdit: () =>
                      RegistrationEditor.role(context, data, index: index),
                  onDelete: () => context.read<EstablishmentBloc>().add(
                    RegistrationEdited(
                      RegistrationField.removeRole,
                      '',
                      index: index,
                    ),
                  ),
                ),
                onTap: () =>
                    RegistrationEditor.role(context, data, index: index),
                titleWidget: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(role.name, style: context.text.item),
                    const SizedBox(height: AppDimens.space8),
                    Wrap(
                      spacing: AppDimens.space6,
                      runSpacing: AppDimens.space6,
                      children: [
                        for (final right in role.summary) AppTag(label: right),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
        AddLink(
          label: 'Ajouter un rôle',
          onPressed: () => RegistrationEditor.role(context, data),
        ),
      ],
    );
  }
}

/// Étape 4 sur ordinateur : grille des droits à cocher.
class RightsMatrix extends StatelessWidget {
  const RightsMatrix({super.key, required this.data});

  final RegistrationDraft data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          style: AppCardStyle.outlined,
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space8,
            AppDimens.space8,
            AppDimens.space8,
            AppDimens.space4,
          ),
          child: AppTable(
            columns: [
              const AppTableColumn('Droit', flex: 2),
              for (final role in data.matrix)
                AppTableColumn(role.name, center: true),
            ],
            rows: [
              for (var k = 0; k < data.rights.length; k++)
                AppTableRow([
                  AppTableText(data.rights[k], bold: true),
                  for (final (index, role) in data.matrix.indexed)
                    AppCheckbox(
                      value: role.rights[k],
                      onChanged: (value) =>
                          context.read<EstablishmentBloc>().add(
                            RegistrationEdited(
                              RegistrationField.saveRole,
                              RoleDraft(
                                name: role.name,
                                summary: role.summary,
                                rights: [...role.rights]..[k] = value,
                              ),
                              index: index,
                            ),
                          ),
                    ),
                ]),
            ],
          ),
        ),
        StepRoles(data: data),
        const SizedBox(height: AppDimens.space14),
      ],
    );
  }
}
