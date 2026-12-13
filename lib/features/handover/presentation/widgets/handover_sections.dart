import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/presentation/widgets/handover_parts.dart';

/// « À faire · 4 » / « Faites · 7 ».
class TaskSwitch extends StatelessWidget {
  const TaskSwitch({super.key, required this.data});

  final HandoverData data;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space4,
    ),
    child: BlocSelector<HandoverBloc, HandoverState, bool>(
      selector: (s) => s.showDone,
      builder: (context, showDone) => SegmentedControl(
        labels: ['À faire · ${data.todo.length}', 'Faites · ${data.doneCount}'],
        selected: showDone ? 1 : 0,
        onChanged: (i) => context.read<HandoverBloc>().add(
          HandoverTabChanged(showDone: i == 1),
        ),
      ),
    ),
  );
}

/// Fil du patient : titre de garde et notes.
class PatientThread extends StatelessWidget {
  const PatientThread({
    super.key,
    required this.data,
    this.title,
    this.action,
    this.onAction,
  });

  final HandoverData data;

  /// Sans titre : « Garde de jour » et la date.
  final String? title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!data.hasPatient)
        const EmptyState(
          icon: AppIcons.user,
          title: "Ouvrez d'abord la fiche d'un patient",
          detail: 'Touchez une tâche ou un lit pour voir ses transmissions.',
        )
      else ...[
        SectionHeader(
          title: title ?? data.shift,
          meta: title == null ? data.shiftDate : null,
          action: action,
          onAction: onAction,
        ),
        NoteThread(notes: data.notes),
      ],
    ],
  );
}

/// Accès à la relève de garde (téléphone, tablette).
class RelayLink extends StatelessWidget {
  const RelayLink({super.key, required this.data});

  final HandoverData data;

  @override
  Widget build(BuildContext context) => ListRow(
    title: data.relayTitle,
    subtitle: data.relayShift,
    chevron: true,
    onTap: () => context.push(AppRoutes.handoverRelay),
  );
}
