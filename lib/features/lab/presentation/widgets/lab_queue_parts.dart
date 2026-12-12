import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';

/// Demande dans la file : examen, patient, étape, attente en minutes.
class LabQueueRow extends StatelessWidget {
  const LabQueueRow({
    super.key,
    required this.request,
    required this.onTap,
    this.highlighted = false,
  });

  final LabRequest request;
  final VoidCallback onTap;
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
  const LabQueueTable({super.key, required this.queue});

  final List<LabRequest> queue;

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
          highlighted: i == 0,
          onTap: () {},
        ),
    ],
  );
}

/// Saisie des paramètres d'un résultat, chacun avec sa norme.
class ResultFields extends StatelessWidget {
  const ResultFields({
    super.key,
    required this.params,
    this.withComment = true,
    this.gap = AppDimens.space14,
    this.padding = const EdgeInsets.all(AppDimens.space16),
  });

  final List<ResultParam> params;
  final bool withComment;
  final double gap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => FormStack(
    gap: gap,
    padding: padding,
    children: [
      for (var i = 0; i < params.length; i++)
        AppField(
          label: params[i].name,
          hint: params[i].hint,
          error: params[i].alert,
          child: AppInput(
            initialValue: params[i].value,
            size: AppInputSize.result,
            unit: params[i].unit,
            look: params[i].alert ? AppInputLook.error : AppInputLook.normal,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
      if (withComment)
        const AppField(
          label: 'Commentaire',
          child: AppInput(placeholder: 'Facultatif', multiline: true),
        ),
    ],
  );
}
