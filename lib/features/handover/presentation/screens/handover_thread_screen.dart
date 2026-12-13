import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_fab.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/handover/presentation/widgets/handover_builder.dart';
import 'package:lopitalo/features/handover/presentation/widgets/handover_sections.dart';
import 'package:lopitalo/features/handover/presentation/widgets/new_handover_sheet.dart';

/// Fil des transmissions d'un patient ; une note peut créer une tâche.
class HandoverThreadScreen extends StatefulWidget {
  const HandoverThreadScreen({super.key});

  @override
  State<HandoverThreadScreen> createState() => _HandoverThreadScreenState();
}

class _HandoverThreadScreenState extends State<HandoverThreadScreen> {
  bool _composerOpened = false;

  @override
  Widget build(BuildContext context) {
    return HandoverBuilder(
      builder: (context, data) {
        final canWriteNote = context.allows(AppAction.writeNotes);
        if (!_composerOpened &&
            data.hasPatient &&
            canWriteNote &&
            GoRouterState.of(context).uri.queryParameters['compose'] ==
                'note') {
          _composerOpened = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              NewHandoverSheet.show(context, data, initialTask: false);
            }
          });
        }
        return AppPage(
          topBar: AppTopBar(
            title: 'Transmissions',
            subtitle: data.patient,
            leading: TopBarLeading.back,
          ),
          body: Stack(
            children: [
              CenteredContent(
                child: ListView(
                  padding: const EdgeInsets.only(
                    bottom: AppDimens.fabClearance,
                  ),
                  children: [PatientThread(data: data)],
                ),
              ),
              if (data.hasPatient && context.allows(AppAction.writeHandover))
                Positioned(
                  right: AppDimens.space16,
                  bottom: AppDimens.space16,
                  child: AppFab(
                    icon: AppIcons.add,
                    label: 'Note',
                    onPressed: () => NewHandoverSheet.show(context, data),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
