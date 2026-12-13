import '../registration_editor.dart';
import '../registration_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/establishment_bloc.dart';
import '../../../domain/usecases/edit_registration.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/edit_delete_actions.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Étape 2 : la liste libre des services.
class StepServices extends StatelessWidget {
  const StepServices({super.key, required this.data});

  final RegistrationDraft data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space16,
            AppDimens.space14,
            AppDimens.space16,
            AppDimens.space0,
          ),
          child: Column(
            children: [
              for (var i = 0; i < data.services.length; i++) ...[
                if (i > 0) const SizedBox(height: AppDimens.listGap),
                _ServiceRow(name: data.services[i], index: i),
              ],
            ],
          ),
        ),
        FormStack(
          children: [
            RegistrationFieldView(
              field: 'services',
              label: 'Ajouter un service',
              builder: (error) => Row(
                children: [
                  Expanded(
                    child: AppInput(
                      look: error ? AppInputLook.error : AppInputLook.normal,
                      key: ValueKey(data.services.length),
                      initialValue: data.newService,
                      onChanged: (v) => context.read<EstablishmentBloc>().add(
                        RegistrationEdited(RegistrationField.newService, v),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimens.space8),
                  AppButton(
                    label: 'Ajouter',
                    style: AppButtonStyle.secondary,
                    compact: true,
                    onPressed: () => context.read<EstablishmentBloc>().add(
                      RegistrationEdited(
                        RegistrationField.addService,
                        data.newService,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.name, required this.index});

  final String name;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.space16,
        AppDimens.space12,
        AppDimens.serviceRowPaddingRight,
        AppDimens.space12,
      ),
      decoration: AppShapes.box(color: p.surface, borderColor: p.line),
      child: Row(
        children: [
          Expanded(child: Text(name, style: context.text.item)),
          EditDeleteActions(
            name: name,
            deleteMessage:
                'Les salles et les lits de ce service seront aussi supprimés du brouillon.',
            onDelete: () => context.read<EstablishmentBloc>().add(
              RegistrationEdited(
                RegistrationField.removeService,
                '',
                index: index,
              ),
            ),
            onEdit: () => RegistrationEditor.show(
              context,
              field: RegistrationField.renameService,
              index: index,
              values: {'name': name},
            ),
          ),
        ],
      ),
    );
  }
}
