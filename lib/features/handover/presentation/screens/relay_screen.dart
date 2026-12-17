import 'package:lopitalo/core/clinical/counted.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/handover/presentation/widgets/handover_builder.dart';
import 'package:lopitalo/features/handover/presentation/widgets/handover_parts.dart';

/// Relève de garde : ce que l'équipe sortante laisse à l'équipe entrante.
class RelayScreen extends StatelessWidget {
  const RelayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return HandoverBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: data.relayTitle,
          subtitle: data.relayShift,
          leading: TopBarLeading.back,
        ),
        footer: FormFooter(
          children: [
            AppButton(
              label: "J'ai pris connaissance",
              onPressed: () => context.pop(),
            ),
          ],
        ),
        body: CenteredContent(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space16,
                  AppDimens.space16,
                  AppDimens.space0,
                ),
                child: Text(data.relayIntro, style: context.text.subtitle),
              ),
              SectionHeader(
                title: '${counted(data.relayCount, 'patient')} à signaler',
                meta: 'sur ${data.relayTotal}',
              ),
              RelayList(entries: data.relay),
            ],
          ),
        ),
      ),
    );
  }
}
