import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_builder.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_queue_parts.dart';

/// Saisir un résultat : chaque paramètre affiche sa norme.
class LabEntryScreen extends StatelessWidget {
  const LabEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LabBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: 'Saisir le résultat',
          subtitle: data.entrySubtitle,
          leading: TopBarLeading.close,
        ),
        footer: FormFooter(
          children: [
            AppButton(
              label: 'Valider le résultat',
              onPressed: () => context.pop(),
            ),
          ],
        ),
        body: CenteredContent(
          child: ListView(children: [ResultFields(params: data.params)]),
        ),
      ),
    );
  }
}
