import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/widgets/forms/app_date_time_input.dart';
import 'package:flutter/material.dart';
import 'package:lopitalo/features/handover/domain/usecases/handover_usecases.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  const NewHandoverSheet({
    super.key,
    required this.data,
    this.initialTask = true,
  });

  final HandoverData data;
  final bool initialTask;

  static Future<void> show(
    BuildContext context,
    HandoverData data, {
    bool initialTask = true,
  }) => showAppSheet<void>(
    context: context,
    builder: (_) => NewHandoverSheet(data: data, initialTask: initialTask),
  );

  @override
  State<NewHandoverSheet> createState() => _NewHandoverSheetState();
}

class _NewHandoverSheetState extends State<NewHandoverSheet> {
  late bool _task = widget.initialTask;
  late int _time = widget.data.taskTime;
  int _recipient = 0;
  DateTime? _customDueAt;
  String _text = '';

  void _submit(bool task) {
    final d = widget.data;
    context.read<HandoverBloc>().add(
      HandoverAdded(
        task
            ? NewHandover.task(
                _text,
                _customDueAt ?? d.taskDueTimes[_time],
                forMe: _recipient == 1,
              )
            : NewHandover.note(_text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final close = Navigator.of(context).pop;
    // Tâche ou note selon les droits ; le choix n'apparaît qu'avec les deux.
    final canTask = context.allows(AppAction.writeCare);
    final canNote = context.allows(AppAction.writeNotes);
    final task = canTask && (_task || !canNote);
    return BlocListener<HandoverBloc, HandoverState>(
      listenWhen: (a, b) => a.actionStatus != b.actionStatus,
      listener: (context, state) {
        if (state.actionStatus == LoadStatus.success) {
          close();
        } else if (state.actionStatus == LoadStatus.failure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(state.actionFailure?.message ?? '')),
            );
        }
      },
      child: AppSheet(
        children: [
          Text('Nouvelle transmission', style: context.text.titleLarge),
          if (canTask && canNote)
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
              placeholder: task
                  ? 'Par ex. : contrôler la température'
                  : 'Ce que l’équipe doit savoir',
              multiline: true,
              onChanged: (v) => setState(() => _text = v),
            ),
          ),
          if (task) ...[
            AppField(
              label: 'À faire à',
              child: ChipWrap(
                children: [
                  AppDateTimeInput(
                    value: _customDueAt,
                    initialValue: d.taskDueTimes[_time],
                    onChanged: (date) => setState(() => _customDueAt = date),
                  ),
                  for (var i = 0; i < d.taskTimes.length; i++)
                    AppChip(
                      label: d.taskTimes[i],
                      selected: _customDueAt == null && i == _time,
                      onTap: () => setState(() {
                        _time = i;
                        _customDueAt = null;
                      }),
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
              AppButton(label: 'Ajouter', onPressed: () => _submit(task)),
            ],
          ),
        ],
      ),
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
