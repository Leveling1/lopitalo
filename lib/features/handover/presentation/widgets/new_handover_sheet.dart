import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';

/// Nouvelle transmission : note ou tâche (avec heure et destinataire).
class NewHandoverSheet extends StatefulWidget {
  const NewHandoverSheet({super.key, required this.data});

  final HandoverData data;

  static Future<void> show(BuildContext context, HandoverData data) =>
      showAppSheet<void>(
        context: context,
        builder: (_) => NewHandoverSheet(data: data),
      );

  @override
  State<NewHandoverSheet> createState() => _NewHandoverSheetState();
}

class _NewHandoverSheetState extends State<NewHandoverSheet> {
  bool _task = true;
  late int _time = widget.data.taskTime;
  int _recipient = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final close = Navigator.of(context).pop;
    return AppSheet(
      children: [
        Text('Nouvelle transmission', style: context.text.titleLarge),
        TwoColumns(
          left: _TypeOption(
            icon: AppIcons.edit,
            label: 'Note',
            selected: !_task,
            onTap: () => setState(() => _task = false),
          ),
          right: _TypeOption(
            icon: AppIcons.check,
            label: 'Tâche',
            selected: _task,
            onTap: () => setState(() => _task = true),
          ),
        ),
        AppField(
          label: 'Texte',
          child: AppInput(
            initialValue: _task ? 'Contrôler la température' : null,
            multiline: true,
          ),
        ),
        if (_task) ...[
          AppField(
            label: 'À faire à',
            child: ChipWrap(
              children: [
                for (var i = 0; i < d.taskTimes.length; i++)
                  AppChip(
                    label: d.taskTimes[i],
                    selected: i == _time,
                    onTap: () => setState(() => _time = i),
                  ),
              ],
            ),
          ),
          AppField(
            label: 'Pour',
            child: ChipWrap(
              children: [
                for (var i = 0; i < d.recipients.length; i++)
                  AppChip(
                    label: d.recipients[i],
                    selected: i == _recipient,
                    onTap: () => setState(() => _recipient = i),
                  ),
              ],
            ),
          ),
        ],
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

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppIcons icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    style: AppCardStyle.outlined,
    emphasis: selected ? AppCardEmphasis.selected : AppCardEmphasis.none,
    padding: const EdgeInsets.all(AppDimens.space14),
    onTap: onTap,
    semanticLabel: label,
    child: Row(
      children: [
        AppIcon(icon, color: context.palette.ink),
        const SizedBox(width: AppDimens.space12),
        Text(label, style: context.text.tableCellBold),
      ],
    ),
  );
}
