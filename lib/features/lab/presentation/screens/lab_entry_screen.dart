import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_action_listener.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_builder.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_entry_pane.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_queue_parts.dart';

/// Saisir un résultat : chaque paramètre affiche sa norme.
class LabEntryScreen extends StatelessWidget {
  const LabEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LabActionListener(
      actions: const {LabAction.result},
      onSuccess: () => context.pop(),
      child: LabBuilder(
        builder: (context, data) {
          final entry = data.entry;
          return AppPage(
            topBar: AppTopBar(
              title: 'Saisir le résultat',
              subtitle: entry?.subtitle,
              leading: TopBarLeading.close,
            ),
            footer: entry == null ? null : LabEntryFooter(entry: entry),
            body: entry == null
                ? const Center(
                    child: EmptyState(
                      icon: AppIcons.checkCircle,
                      title: 'Aucune demande en attente',
                    ),
                  )
                : CenteredContent(
                    child: ListView(children: [ResultFields(entry: entry)]),
                  ),
          );
        },
      ),
    );
  }
}
