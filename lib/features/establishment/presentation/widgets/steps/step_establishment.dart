import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Étape 1 : nom, type, lieu et fuseau horaire.
class StepEstablishment extends StatelessWidget {
  const StepEstablishment({super.key, required this.data});

  final RegistrationDraft data;

  @override
  Widget build(BuildContext context) {
    return FormStack(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.space16,
        AppDimens.space20,
        AppDimens.space16,
        AppDimens.space16,
      ),
      children: [
        AppField(
          label: "Nom de l'établissement",
          child: AppInput(initialValue: data.name),
        ),
        AppField(
          label: 'Type',
          child: ChipWrap(
            children: [
              for (final type in data.types)
                AppChip(label: type, selected: type == data.type, onTap: () {}),
            ],
          ),
        ),
        TwoColumns(
          left: AppField(
            label: 'Pays',
            child: AppInput(
              initialValue: data.country,
              trailingIcon: AppIcons.chevronDown,
            ),
          ),
          right: AppField(
            label: 'Ville',
            child: AppInput(initialValue: data.city),
          ),
        ),
        AppField(
          label: 'Fuseau horaire',
          hint: 'Sert aux heures des relevés et des rappels.',
          child: AppInput(
            initialValue: data.timezone,
            trailingIcon: AppIcons.chevronDown,
          ),
        ),
      ],
    );
  }
}
