import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';

/// Demande dans la file : examen, patient, étape, attente en minutes.
class LabQueueRow extends StatelessWidget {
  const LabQueueRow({
    super.key,
    required this.request,
    required this.onTap,
    this.highlighted = false,
  });

  final LabRequest request;

  /// `null` : simple consultation (pas le droit de saisir le résultat).
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    final r = request;
    return ListRow(
      highlighted: highlighted,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      onTap: onTap,
      title: r.exam,
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${r.place} · ${r.patient}',
            style: t.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(r.step, style: t.caption),
        ],
      ),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: AppDimens.waitMinWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              r.wait,
              style: r.urgent
                  ? t.queueWait.copyWith(color: p.urgent)
                  : t.queueWait,
            ),
            Text("d'attente", style: t.caption),
          ],
        ),
      ),
    );
  }
}

/// Toutes les demandes en tableau (poste du laboratoire).
class LabQueueTable extends StatelessWidget {
  const LabQueueTable({
    super.key,
    required this.queue,
    required this.selectedId,
    required this.onTap,
  });

  final List<LabRequest> queue;
  final String? selectedId;
  final ValueChanged<LabRequest> onTap;

  @override
  Widget build(BuildContext context) => AppTable(
    columns: const [
      AppTableColumn('Examen', flex: 1.6),
      AppTableColumn('Patient', flex: 1.2),
      AppTableColumn('Service · lit', flex: 1.3),
      AppTableColumn('Demandé'),
      AppTableColumn('Attente'),
      AppTableColumn('État', flex: 1),
    ],
    rows: [
      for (var i = 0; i < queue.length; i++)
        AppTableRow(
          [
            Wrap(
              spacing: AppDimens.space8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppTableText(queue[i].exam, bold: true),
                if (queue[i].urgent)
                  const PriorityTag(
                    label: 'Urgent',
                    tone: PriorityTone.urgent,
                    size: PriorityTagSize.small,
                  ),
              ],
            ),
            AppTableText(queue[i].patient),
            AppTableText(queue[i].place),
            AppTableText(queue[i].requested, mono: true),
            AppTableText(
              queue[i].wait,
              mono: true,
              bold: true,
              alert: queue[i].urgent,
            ),
            AppTableText(queue[i].state),
          ],
          highlighted: queue[i].id == selectedId,
          onTap: () => onTap(queue[i]),
        ),
    ],
  );
}

/// Saisie libre du résultat de la demande sélectionnée.
class ResultFields extends StatelessWidget {
  const ResultFields({
    super.key,
    required this.entry,
    this.gap = AppDimens.space14,
    this.padding = const EdgeInsets.all(AppDimens.space16),
  });

  final LabEntry entry;
  final double gap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LabBloc>();
    final comment = context.select((LabBloc b) => b.state.comment);
    return FormStack(
      gap: gap,
      padding: padding,
      children: [
        AppField(
          key: ValueKey('${entry.requestId}-result'),
          label: 'Résultat de l’examen',
          child: AppInput(
            initialValue: comment,
            placeholder: 'Saisissez le résultat de l’examen…',
            multiline: true,
            onChanged: (v) => bloc.add(LabCommentChanged(v)),
          ),
        ),
      ],
    );
  }
}
