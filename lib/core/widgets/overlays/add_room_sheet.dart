import 'package:flutter/widgets.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_button.dart';
import '../data/bed_chips.dart';
import '../forms/app_field.dart';
import '../forms/app_input.dart';
import 'app_sheet.dart';
import 'sheet_actions.dart';

/// Feuille « Ajouter une salle » : les lits se créent en série.
class AddRoomSheet extends StatelessWidget {
  const AddRoomSheet({
    super.key,
    required this.name,
    required this.prefix,
    required this.beds,
  });

  /// Valeurs proposées : nom, préfixe et lits créés.
  final String name;
  final String prefix;
  final List<String> beds;

  static Future<void> show(
    BuildContext context, {
    required String name,
    required String prefix,
    required List<String> beds,
  }) => showAppSheet<void>(
    context: context,
    builder: (_) => AddRoomSheet(name: name, prefix: prefix, beds: beds),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final close = Navigator.of(context).pop;
    return AppSheet(
      children: [
        Text('Ajouter une salle', style: t.titleLarge),
        TwoColumns(
          left: AppField(
            label: 'Nom',
            child: AppInput(initialValue: name),
          ),
          right: AppField(
            label: 'Préfixe des lits',
            child: AppInput(initialValue: prefix, mono: true),
          ),
        ),
        AppField(
          label: 'Nombre de lits',
          child: AppInput(initialValue: '${beds.length}', mono: true),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lits créés', style: t.caption),
            const SizedBox(height: AppDimens.space8),
            BedChips(beds: beds),
          ],
        ),
        SheetActions(
          children: [
            AppButton(
              label: 'Annuler',
              style: AppButtonStyle.secondary,
              onPressed: close,
            ),
            AppButton(label: 'Ajouter', onPressed: close),
          ],
        ),
      ],
    );
  }
}
