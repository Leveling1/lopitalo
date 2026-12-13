import 'package:flutter_bloc/flutter_bloc.dart';
import '../registration_field.dart';
import '../../../domain/entities/registration_location.dart';
import '../../bloc/establishment_bloc.dart';
import '../../../domain/usecases/edit_registration.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Étape 1 : identité et localisation de l’établissement.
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
        RegistrationFieldView(
          field: 'name',
          required: true,
          label: "Nom de l'établissement",
          builder: (error) => AppInput(
            look: error ? AppInputLook.error : AppInputLook.normal,
            initialValue: data.name,
            onChanged: (v) => context.read<EstablishmentBloc>().add(
              RegistrationEdited(RegistrationField.name, v),
            ),
          ),
        ),
        RegistrationFieldView(
          field: 'type',
          label: 'Type',
          builder: (_) => ChipWrap(
            children: [
              for (final type in data.types)
                AppChip(
                  label: type,
                  selected: type == data.type,
                  onTap: () => context.read<EstablishmentBloc>().add(
                    RegistrationEdited(RegistrationField.type, type),
                  ),
                ),
            ],
          ),
        ),
        TwoColumns(
          left: RegistrationFieldView(
            field: 'country',
            required: true,
            label: 'Pays',
            builder: (error) => AppDropdown(
              error: error,
              label: 'Pays',
              value: data.country,
              optionLabel: RegistrationLocation.label,
              options: data.countryOptions,
              onChanged: (v) => context.read<EstablishmentBloc>().add(
                RegistrationEdited(RegistrationField.country, v),
              ),
            ),
          ),
          right: RegistrationFieldView(
            field: 'city',
            required: true,
            label: 'Ville',
            builder: (error) => AppDropdown(
              error: error,
              label: 'Ville',
              value: data.city,
              options: data.cityOptions,
              onChanged: (v) => context.read<EstablishmentBloc>().add(
                RegistrationEdited(RegistrationField.city, v),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
