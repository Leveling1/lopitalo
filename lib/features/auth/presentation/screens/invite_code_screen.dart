import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/app_avatar.dart';
import 'package:lopitalo/core/widgets/data/establishment_banner.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/otp_field.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/auth/presentation/widgets/access_builder.dart';

/// Code d'invitation : le code montre l'établissement et la personne avant
/// d'aller plus loin.
class InviteCodeScreen extends StatelessWidget {
  const InviteCodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppPage(
      topBar: const AppTopBar(
        title: "Code d'invitation",
        leading: TopBarLeading.back,
      ),
      footer: FormFooter(
        children: [
          AppButton(
            label: "C'est bien moi",
            onPressed: () => context.push(AppRoutes.activate),
          ),
        ],
      ),
      body: AccessBuilder(
        builder: (context, data) {
          final account = data.invitedAccount;
          return CenteredContent(
            child: ListView(
              children: [
                FormStack(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.space16,
                    AppDimens.space20,
                    AppDimens.space16,
                    AppDimens.space16,
                  ),
                  children: [
                    AppField(
                      label: "Code reçu de l'administrateur",
                      hint: 'Majuscules et chiffres, sans espace.',
                      child: OtpField(initialValue: account.inviteCode),
                    ),
                  ],
                ),
                const SectionHeader(title: 'Compte trouvé'),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.space16,
                  ),
                  child: AppCard(
                    style: AppCardStyle.outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        EstablishmentBanner(
                          name: data.establishment.name,
                          detail: data.establishment.place,
                        ),
                        const SizedBox(height: AppDimens.space14),
                        Row(
                          children: [
                            AppAvatar(
                              initials: account.initials,
                              size: AppAvatarSize.large,
                            ),
                            const SizedBox(width: AppDimens.space12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(account.fullName, style: t.titleLarge),
                                  Text(
                                    '${account.roleLabel} · '
                                    '${account.serviceName}',
                                    style: t.subtitle,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.space16,
                    AppDimens.space12,
                    AppDimens.space16,
                    AppDimens.space16,
                  ),
                  child: Text(
                    "Ce n'est pas vous ? Vérifiez le code avec "
                    "l'administrateur.",
                    style: t.subtitle,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
