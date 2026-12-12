import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/core/widgets/surfaces/qr_card.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_builder.dart';

/// Code d'activation à montrer en personne ou à envoyer.
class UserActivationScreen extends StatelessWidget {
  const UserActivationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return UsersBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: "Code d'activation",
          subtitle: data.pending.name,
          leading: TopBarLeading.close,
        ),
        footer: FormFooter(
          children: [
            AppButton(
              label: 'Envoyer par SMS',
              icon: AppIcons.share,
              style: AppButtonStyle.secondary,
              onPressed: () {},
            ),
          ],
        ),
        body: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space16,
              vertical: AppDimens.space20,
            ),
            children: [
              QrCard(
                children: [
                  Semantics(
                    label: "Code d'activation ${data.code.$1} ${data.code.$2}",
                    excludeSemantics: true,
                    child: Text(
                      '${data.code.$1} · ${data.code.$2}',
                      style: t.activationCode,
                    ),
                  ),
                  Text(
                    data.codeHelp,
                    textAlign: TextAlign.center,
                    style: t.subtitle,
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.space16),
              AppCard(
                child: Row(
                  children: [
                    AppIcon(AppIcons.clock, color: context.palette.ink),
                    const SizedBox(width: AppDimens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data.codeValidity, style: t.item),
                          Text(data.codeValidityDetail, style: t.subtitle),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
