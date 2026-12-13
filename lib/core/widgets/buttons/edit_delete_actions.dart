import 'package:flutter/widgets.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import '../overlays/app_sheet.dart';
import '../overlays/sheet_actions.dart';
import 'app_button.dart';
import 'app_icon_button.dart';

/// Actions communes aux éléments modifiables d'une liste.
class EditDeleteActions extends StatelessWidget {
  const EditDeleteActions({
    super.key,
    required this.name,
    required this.onEdit,
    required this.onDelete,
    this.deleteMessage,
  });
  final String name;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String? deleteMessage;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIconButton(
        icon: AppIcons.edit,
        label: 'Modifier $name',
        onPressed: onEdit,
      ),
      AppIconButton(
        icon: AppIcons.delete,
        label: 'Supprimer $name',
        onPressed: () => showAppSheet<void>(
          context: context,
          builder: (sheetContext) => AppSheet(
            children: [
              Text('Supprimer $name ?', style: context.text.titleLarge),
              if (deleteMessage != null)
                Text(deleteMessage!, style: context.text.body),
              SheetActions(
                children: [
                  AppButton(
                    label: 'Annuler',
                    style: AppButtonStyle.secondary,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                  AppButton(
                    label: 'Supprimer',
                    style: AppButtonStyle.danger,
                    onPressed: () {
                      onDelete();
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
