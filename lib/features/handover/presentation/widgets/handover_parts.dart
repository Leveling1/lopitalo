import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/app_avatar.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';

/// Fil des notes d'un patient, la plus récente en haut.
class NoteThread extends StatelessWidget {
  const NoteThread({super.key, required this.notes});

  final List<HandoverNote> notes;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const SizedBox(height: AppDimens.listGap),
            AppCard(
              style: AppCardStyle.filled,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.space16,
                vertical: AppDimens.space14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppAvatar(
                        initials: notes[i].initials,
                        size: AppAvatarSize.small,
                      ),
                      const SizedBox(width: AppDimens.space10),
                      Expanded(
                        child: Text(notes[i].author, style: t.tableCellBold),
                      ),
                      Text(notes[i].time, style: t.monoSubtitle),
                    ],
                  ),
                  const SizedBox(height: AppDimens.space8),
                  Text(notes[i].text, style: t.bodyInk),
                  if (notes[i].task != null) ...[
                    const SizedBox(height: AppDimens.space8),
                    AppTag(
                      label: 'Tâche créée · ${notes[i].task}',
                      icon: AppIcons.clock,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tâches à heure fixe, avec de grandes cases à cocher.
class TaskList extends StatelessWidget {
  const TaskList({super.key, required this.tasks});

  final List<CareTask> tasks;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final canCheck = context.allows(AppAction.writeCare);
    return DividedColumn(
      children: [
        for (final task in tasks)
          ListRow(
            minHeight: AppDimens.taskRowHeight,
            gap: AppDimens.space14,
            leading: AppCheckbox(
              value: task.done,
              large: true,
              alert: task.late,
              onChanged: canCheck
                  ? (_) => context.read<HandoverBloc>().add(
                      HandoverTaskToggled(task),
                    )
                  : null,
            ),
            titleWidget: Text(
              task.title,
              style: task.done
                  ? t.item.copyWith(
                      color: p.inkSecondary,
                      decoration: TextDecoration.lineThrough,
                    )
                  : t.item,
            ),
            subtitle: task.detail,
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  task.time,
                  style: task.late
                      ? t.monoSmall
                            .withWeight(t.monoStrong.fontWeight!)
                            .copyWith(color: p.urgent)
                      : t.monoSmall,
                ),
                if (task.late)
                  Text(
                    'en retard',
                    style: t.captionBold.copyWith(color: p.urgent),
                  ),
              ],
            ),
            onTap: task.done
                ? null
                : () {
                    context.read<HandoverBloc>().add(HandoverTaskOpened(task));
                    context.push(AppRoutes.handoverThread);
                  },
          ),
      ],
    );
  }
}

/// Relève de garde : patients à signaler, priorités d'abord.
class RelayList extends StatelessWidget {
  const RelayList({super.key, required this.entries});

  final List<RelayEntry> entries;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return DividedColumn(
      children: [
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space16,
              vertical: AppDimens.space14,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: AppDimens.relayBedWidth,
                  child: BedNumber(e.bed),
                ),
                const SizedBox(width: AppDimens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppDimens.space8,
                        runSpacing: AppDimens.space4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(e.patient, style: t.item),
                          PriorityTag(
                            label: e.priority,
                            tone: e.tone,
                            size: PriorityTagSize.small,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimens.space4),
                      Text(e.text, style: t.subtitleInk),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
