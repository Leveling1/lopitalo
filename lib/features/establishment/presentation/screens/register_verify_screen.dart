import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/data/app_avatar.dart';
import 'package:lopitalo/core/widgets/forms/otp_field.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/registration_builder.dart';

/// Vérifier l'adresse e-mail du premier administrateur par un code.
class RegisterVerifyScreen extends StatelessWidget {
  const RegisterVerifyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return AppPage(
      topBar: const AppTopBar(
        title: "Vérifier l'adresse e-mail",
        leading: TopBarLeading.back,
      ),
      footer: FormFooter(
        children: [
          AppButton(
            label: 'Vérifier',
            onPressed: () => context.go(AppRoutes.registerDone),
          ),
        ],
      ),
      body: RegistrationBuilder(
        builder: (context, data) => CenteredContent(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space16,
              vertical: AppDimens.space24,
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AppAvatar(
                  icon: AppIcons.mail,
                  size: AppAvatarSize.large,
                  iconSize: AppDimens.iconHero,
                ),
              ),
              const SizedBox(height: AppDimens.space20),
              Text('Entrez le code reçu', style: t.headlineSmall),
              const SizedBox(height: AppDimens.space8),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          'Un code à ${data.codeLength} chiffres a été envoyé '
                          'à ',
                    ),
                    TextSpan(
                      text: data.admin.email,
                      style: t.bodyLarge.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
                style: t.bodyLarge,
              ),
              const SizedBox(height: AppDimens.space20),
              Center(
                child: OtpField(
                  length: data.codeLength,
                  initialValue: data.codeDigits,
                  digitsOnly: true,
                ),
              ),
              const SizedBox(height: AppDimens.space20),
              Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: 'Renvoyer dans ',
                        children: [
                          TextSpan(text: data.resendIn, style: t.monoSmall),
                        ],
                      ),
                      style: t.subtitle,
                    ),
                  ),
                  AppLinkButton(
                    label: "Modifier l'adresse",
                    dense: true,
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.space20),
              AppCard(
                child: Text(
                  'Cette étape demande une connexion. Tout le reste '
                  'fonctionnera ensuite sans réseau.',
                  style: t.subtitle.copyWith(color: p.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
