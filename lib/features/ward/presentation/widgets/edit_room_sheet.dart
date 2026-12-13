import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/usecases/manage_ward_rooms.dart';

/// Champs de modification d'une salle ; validation assurée par le use case.
class EditRoomSheet extends StatefulWidget {
  const EditRoomSheet({super.key, required this.room});
  final WardRoom room;

  static Future<EditWardRoomParams?> show(
    BuildContext context,
    WardRoom room,
  ) => showAppSheet<EditWardRoomParams>(
    context: context,
    builder: (_) => EditRoomSheet(room: room),
  );

  @override
  State<EditRoomSheet> createState() => _EditRoomSheetState();
}

class _EditRoomSheetState extends State<EditRoomSheet> {
  late String _name = widget.room.name;
  late String _prefix = widget.room.prefix;
  late String _count = '${widget.room.beds.length}';

  @override
  Widget build(BuildContext context) => AppSheet(
    children: [
      Text('Modifier la salle', style: context.text.titleLarge),
      AppField(
        label: 'Nom',
        child: AppInput(initialValue: _name, onChanged: (v) => _name = v),
      ),
      AppField(
        label: 'Préfixe des lits',
        child: AppInput(initialValue: _prefix, onChanged: (v) => _prefix = v),
      ),
      AppField(
        label: 'Nombre de lits',
        child: AppInput(
          initialValue: _count,
          keyboardType: TextInputType.number,
          onChanged: (v) => _count = v,
        ),
      ),
      Text(
        'Les lits conservés gardent leur affectation. Les lits supprimés '
        'doivent être vides.',
        style: context.text.subtitle,
      ),
      SheetActions(
        children: [
          AppButton(
            label: 'Annuler',
            style: AppButtonStyle.secondary,
            onPressed: Navigator.of(context).pop,
          ),
          AppButton(
            label: 'Enregistrer',
            onPressed: () => Navigator.of(context).pop(
              EditWardRoomParams(
                widget.room.id,
                _name,
                _prefix,
                int.tryParse(_count) ?? 0,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
