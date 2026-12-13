import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/add_link.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';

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
            for (final role in data.roles)
              ListRow(
                chevron: true,
                onTap: () {},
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
          onPressed: () => _send(context, const EstablishmentRoleAdded()),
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
                  for (var r = 0; r < data.matrix.length; r++)
                    AppCheckbox(
                      value: data.matrix[r].rights[k],
                      onChanged: (v) =>
                          _send(context, EstablishmentRightToggled(r, k, v)),
                    ),
                ]),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.space14),
        AppLinkButton(
          label: 'Ajouter un rôle',
          icon: AppIcons.add,
          dense: true,
          onPressed: () => _send(context, const EstablishmentRoleAdded()),
        ),
      ],
    );
  }
}

void _send(BuildContext context, EstablishmentEvent event) =>
    context.read<EstablishmentBloc>().add(event);
