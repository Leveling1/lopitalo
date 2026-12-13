import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../../organization/bed_labels.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_button.dart';
import '../data/bed_chips.dart';
import '../forms/app_field.dart';
import '../forms/app_input.dart';
import 'app_sheet.dart';
import 'sheet_actions.dart';

/// Salle saisie dans la feuille.
class AddedRoom {
  const AddedRoom({
    required this.name,
    required this.prefix,
    required this.bedCount,
  });

  final String name;
  final String prefix;
  final int bedCount;
}

/// Feuille « Ajouter une salle » : les lits se créent en série.
class AddRoomSheet extends StatefulWidget {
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

  /// Renvoie la salle saisie, ou `null` si la personne annule.
  static Future<AddedRoom?> show(
    BuildContext context, {
    required String name,
    required String prefix,
    required List<String> beds,
  }) => showAppSheet<AddedRoom>(
    context: context,
    builder: (_) => AddRoomSheet(name: name, prefix: prefix, beds: beds),
  );

  @override
  State<AddRoomSheet> createState() => _AddRoomSheetState();
}

class _AddRoomSheetState extends State<AddRoomSheet> {
  // État des champs (visuel).
  late String _name = widget.name;
  late String _prefix = widget.prefix;
  late int _count = widget.beds.length;

  void _add() {
    if (_name.trim().isEmpty || _count <= 0) return;
    Navigator.of(context).pop(
      AddedRoom(name: _name.trim(), prefix: _prefix.trim(), bedCount: _count),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppSheet(
      children: [
        Text('Ajouter une salle', style: t.titleLarge),
        TwoColumns(
          left: AppField(
            label: 'Nom',
            child: AppInput(
              initialValue: widget.name,
              onChanged: (v) => setState(() => _name = v),
            ),
          ),
          right: AppField(
            label: 'Préfixe des lits',
            child: AppInput(
              initialValue: widget.prefix,
              mono: true,
              onChanged: (v) => setState(() => _prefix = v),
            ),
          ),
        ),
        AppField(
          label: 'Nombre de lits',
          child: AppInput(
            initialValue: '${widget.beds.length}',
            mono: true,
            keyboardType: TextInputType.number,
            onChanged: (v) => setState(() => _count = int.tryParse(v) ?? 0),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lits créés', style: t.caption),
            const SizedBox(height: AppDimens.space8),
            BedChips(beds: BedLabels.series(_prefix, _count)),
          ],
        ),
        SheetActions(
          children: [
            AppButton(
              label: 'Annuler',
              style: AppButtonStyle.secondary,
              onPressed: Navigator.of(context).pop,
            ),
            AppButton(label: 'Ajouter', onPressed: _add),
          ],
        ),
      ],
    );
  }
}
