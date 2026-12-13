import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_fab.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/presentation/widgets/handover_builder.dart';
import 'package:lopitalo/features/handover/presentation/widgets/handover_parts.dart';
import 'package:lopitalo/features/handover/presentation/widgets/handover_sections.dart';
import 'package:lopitalo/features/handover/presentation/widgets/new_handover_sheet.dart';

/// Transmissions : tâches à heure fixe, fil du patient, relève de garde.
class HandoverScreen extends StatelessWidget {
  const HandoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return HandoverBuilder(
      builder: (context, data) => AppPage(
        navigation: true,
        topBar: MainTopBar(
          leading: layout.isPhone ? TopBarLeading.back : TopBarLeading.none,
          title: layout.isPhone ? 'À faire' : 'Transmissions',
          subtitle: '${data.service} · ${data.shift.toLowerCase()}',
          desktopTitle: 'Transmissions',
          serviceSelector: false,
        ),
        body: switch (layout) {
          AppLayout.phone => _PhoneTodo(data: data),
          AppLayout.tablet => _TabletView(data: data),
          AppLayout.desktop => _DesktopView(data: data),
        },
      ),
    );
  }
}

class _PhoneTodo extends StatelessWidget {
  const _PhoneTodo({required this.data});

  final HandoverData data;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: AppDimens.space16),
    children: [
      TaskSwitch(data: data),
      BlocSelector<HandoverBloc, HandoverState, bool>(
        selector: (s) => s.showDone,
        builder: (context, showDone) => showDone
            ? TaskList(tasks: data.recentDone)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeader(
                    title: 'Cet après-midi',
                    meta: 'par heure',
                  ),
                  TaskList(tasks: data.todo),
                  const SectionHeader(title: 'Faites récemment'),
                  TaskList(tasks: data.latestDone),
                ],
              ),
      ),
      const SectionHeader(title: 'Équipe suivante'),
      RelayLink(data: data),
    ],
  );
}

class _TabletView extends StatelessWidget {
  const _TabletView({required this.data});

  final HandoverData data;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      SplitPanes(
        children: [
          Pane(
            width: AppDimens.tasksPaneWidth,
            divider: PaneDivider.right,
            child: ListView(
              children: [
                TaskSwitch(data: data),
                BlocSelector<HandoverBloc, HandoverState, bool>(
                  selector: (s) => s.showDone,
                  builder: (context, showDone) =>
                      TaskList(tasks: showDone ? data.recentDone : data.todo),
                ),
                RelayLink(data: data),
              ],
            ),
          ),
          Pane(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppDimens.fabClearance),
              children: [
                PatientThread(
                  data: data,
                  title: data.patient,
                  action: 'Fiche',
                  onAction: () => context.push(AppRoutes.patientFile),
                ),
              ],
            ),
          ),
        ],
      ),
      if (data.hasPatient && context.allows(AppAction.writeHandover))
        Positioned(
          right: AppDimens.space24,
          bottom: AppDimens.space36,
          child: AppFab(
            icon: AppIcons.add,
            label: 'Note',
            onPressed: () => NewHandoverSheet.show(context, data),
          ),
        ),
    ],
  );
}

class _DesktopView extends StatelessWidget {
  const _DesktopView({required this.data});

  final HandoverData data;

  @override
  Widget build(BuildContext context) => SplitPanes(
    children: [
      Pane(
        width: AppDimens.tasksPaneWidthDesktop,
        divider: PaneDivider.right,
        child: ListView(
          children: [
            SectionHeader(
              title: 'À faire',
              meta: '${data.todo.length} · triées par heure',
            ),
            TaskList(tasks: data.todo),
          ],
        ),
      ),
      Pane(
        child: ListView(
          children: [
            SectionHeader(
              title: '${data.relayTitle} · jour → nuit',
              action: 'Imprimer',
              onAction: () {},
              padding: const EdgeInsets.fromLTRB(
                AppDimens.space16,
                AppDimens.space20,
                AppDimens.space16,
                AppDimens.space10,
              ),
            ),
            RelayList(entries: data.relay),
          ],
        ),
      ),
      Pane(
        width: AppDimens.paneDetail,
        divider: PaneDivider.left,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppDimens.space16),
          children: [
            PatientThread(
              data: data,
              title: data.patient,
              action: data.hasPatient && context.allows(AppAction.writeHandover)
                  ? 'Ajouter'
                  : null,
              onAction: () => NewHandoverSheet.show(context, data),
            ),
          ],
        ),
      ),
    ],
  );
}
