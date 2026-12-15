import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/establishment_bloc.dart';
import 'package:go_router/go_router.dart';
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
class RegisterVerifyScreen extends StatefulWidget {
  const RegisterVerifyScreen({super.key});

  @override
  State<RegisterVerifyScreen> createState() => _RegisterVerifyScreenState();
}

class _RegisterVerifyScreenState extends State<RegisterVerifyScreen> {
  String _code = '';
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
          BlocSelector<EstablishmentBloc, EstablishmentState, bool>(
            selector: (s) => s.busy,
            builder: (context, busy) => AppButton(
              isLoading: busy,
              label: 'Vérifier',
              onPressed: () => context.read<EstablishmentBloc>().add(
                RegistrationVerified(_code),
              ),
            ),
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
              Text('Confirmez votre adresse e-mail', style: t.headlineSmall),
              const SizedBox(height: AppDimens.space8),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'Un e-mail de confirmation a été envoyé à '),
                    TextSpan(
                      text: data.admin.email,
                      style: t.bodyLarge
                          .withWeight(t.subtitleStrong.fontWeight!)
                          .copyWith(color: p.ink),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
                style: t.bodyLarge,
              ),
              const SizedBox(height: AppDimens.space20),
              Text(
                'Ouvrez le lien reçu, puis revenez ici. Si votre e-mail contient un code, vous pouvez aussi le saisir ci-dessous.',
                style: t.bodyLarge,
              ),
              BlocSelector<EstablishmentBloc, EstablishmentState, bool>(
                selector: (s) => s.busy,
                builder: (context, busy) => AppButton(
                  isLoading: busy,
                  label: 'J’ai confirmé mon e-mail',
                  onPressed: () => context.read<EstablishmentBloc>().add(
                    const RegistrationSubmitted(),
                  ),
                ),
              ),
              Center(
                child: OtpField(
                  length: data.codeLength,
                  initialValue: data.codeDigits,
                  digitsOnly: true,
                  onCompleted: (v) => _code = v,
                ),
              ),
              const SizedBox(height: AppDimens.space20),
              Row(
                children: [
                  Expanded(
                    child: AppLinkButton(
                      label: 'Renvoyer le code',
                      dense: true,
                      onPressed: () => context.read<EstablishmentBloc>().add(
                        const RegistrationResent(),
                      ),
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
