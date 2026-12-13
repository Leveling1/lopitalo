import 'package:flutter/material.dart';
import '../../themes/app_theme.dart';
import '../data/list_row.dart';
import 'app_sheet.dart';

/// Choix unique ; une valeur vide réinitialise le filtre.
Future<String?> showFilterChoiceSheet({
  required BuildContext context,
  required String title,
  required List<String> choices,
  required String selected,
}) => showAppSheet<String>(
  context: context,
  builder: (context) => AppSheet(
    children: [
      Text(title, style: context.text.headlineSmall),
      ListRow(
        title: 'Tous',
        highlighted: selected.isEmpty,
        onTap: () => Navigator.of(context).pop(''),
      ),
      for (final choice in choices)
        ListRow(
          title: choice,
          highlighted: selected == choice,
          onTap: () => Navigator.of(context).pop(choice),
        ),
    ],
  ),
);
