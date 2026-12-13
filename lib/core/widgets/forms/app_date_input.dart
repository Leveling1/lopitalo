import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';

/// Date facultative choisie au calendrier ; annuler conserve la saisie.
class AppDateInput extends StatelessWidget {
  const AppDateInput({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
  });
  final DateTime? firstDate;
  final DateTime? lastDate;
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppDimens.space8,
    runSpacing: AppDimens.space8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      AppChip(
        label: value == null
            ? 'Choisir une date'
            : MaterialLocalizations.of(context).formatMediumDate(value!),
        selected: value != null,
        onTap: () async {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final selected = await showDatePicker(
            context: context,
            initialDate: value ?? today,
            firstDate: firstDate ?? today,
            lastDate: lastDate ?? DateTime(today.year + 10),
            helpText: label,
            cancelText: 'Annuler',
            confirmText: 'Choisir',
          );
          if (selected != null && context.mounted) onChanged(selected);
        },
      ),
      if (value != null)
        AppLinkButton(
          label: 'Effacer la date',
          onPressed: () => onChanged(null),
        ),
    ],
  );
}
