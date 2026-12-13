import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/widgets/forms/app_date_input.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'admission_fields.dart';

/// Informations complémentaires de l'identité pédiatrique.
class AdmissionPediatricFields extends StatelessWidget {
  const AdmissionPediatricFields({
    super.key,
    required this.fields,
    required this.onChanged,
  });
  final AdmissionFields fields;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => FormStack(
    children: [
      AppField(
        label: 'Date de naissance',
        child: AppDateInput(
          label: 'Date de naissance',
          value: fields.birthDate,
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
          onChanged: (date) {
            fields.birthDate = date;
            onChanged();
          },
        ),
      ),
      AppField(
        label: 'Parent / accompagnant',
        child: AppInput(
          initialValue: fields.contactName,
          onChanged: (v) => fields.contactName = v,
        ),
      ),
      TwoColumns(
        left: AppField(
          label: 'Terme de naissance',
          child: AppInput(
            initialValue: fields.gestationalAge,
            unit: 'SA',
            mono: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (v) => fields.gestationalAge = v,
          ),
        ),
        right: AppField(
          label: 'Poids de naissance',
          child: AppInput(
            initialValue: fields.birthWeight,
            unit: 'kg',
            mono: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (v) => fields.birthWeight = v,
          ),
        ),
      ),
      AppField(
        label: 'Alimentation / allaitement',
        child: AppInput(
          initialValue: fields.feeding,
          onChanged: (v) => fields.feeding = v,
        ),
      ),
      AppField(
        label: 'Statut vaccinal',
        child: AppInput(
          initialValue: fields.vaccination,
          onChanged: (v) => fields.vaccination = v,
        ),
      ),
      AppField(
        label: 'État nutritionnel / observations',
        child: AppInput(
          initialValue: fields.nutrition,
          multiline: true,
          onChanged: (v) => fields.nutrition = v,
        ),
      ),
    ],
  );
}
