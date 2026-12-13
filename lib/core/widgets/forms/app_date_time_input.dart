import 'package:flutter/material.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';

/// Choix explicite d'une date et d'une heure, conservées si on annule.
class AppDateTimeInput extends StatelessWidget {
  const AppDateTimeInput({
    super.key,
    required this.value,
    required this.initialValue,
    required this.onChanged,
  });

  final DateTime? value;
  final DateTime initialValue;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => AppChip(
    label: value == null ? 'Date et heure' : ClinicalFormat.dateTime(value!),
    selected: value != null,
    onTap: () async {
      final initial = (value ?? initialValue).toLocal();
      final date = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(initial.year - 1),
        lastDate: DateTime(initial.year + 10),
        helpText: 'Date de la tâche',
        cancelText: 'Annuler',
        confirmText: 'Valider',
      );
      if (date == null || !context.mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
        helpText: 'Heure de la tâche',
        cancelText: 'Annuler',
        confirmText: 'Valider',
        hourLabelText: 'Heure',
        minuteLabelText: 'Minute',
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      );
      if (time == null || !context.mounted) return;
      onChanged(
        DateTime(date.year, date.month, date.day, time.hour, time.minute),
      );
    },
  );
}
