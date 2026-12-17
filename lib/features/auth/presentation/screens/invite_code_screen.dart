import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/link_prompt.dart';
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
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/access_builder.dart';

/// Code d'invitation : le code montre l'établissement et la personne avant
/// d'aller plus loin.
class InviteCodeScreen extends StatefulWidget {
  const InviteCodeScreen({super.key, this.initialCode = ''});
  final String initialCode;

  @override
  State<InviteCodeScreen> createState() => _InviteCodeScreenState();
}

class _InviteCodeScreenState extends State<InviteCodeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(AuthInviteChanged(widget.initialCode));
  }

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
          BlocSelector<AuthBloc, AuthState, bool>(
            selector: (s) =>
                s.inviteStatus == LoadStatus.success &&
                s.data?.invitedAccount != null,
            builder: (context, found) => AppButton(
              label: "C'est bien moi",
              onPressed: found ? () => context.push(AppRoutes.activate) : null,
            ),
          ),
        ],
      ),
      body: AccessBuilder(
        builder: (context, data) {
          final account = data.invitedAccount;
          final establishment = account?.establishment ?? data.establishment;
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
                    Text(
                      'Ce code sert une seule fois, pour activer votre compte. '
                      'Ensuite, vous vous connecterez avec le code de votre '
                      'établissement, vos nom, postnom et prénom, et votre mot '
                      'de passe.',
                      style: t.subtitle,
                    ),
                    LinkPrompt(
                      question: 'Compte déjà activé ?',
                      label: 'Se connecter',
                      onPressed: () => context.go(AppRoutes.auth),
                    ),
                    BlocSelector<AuthBloc, AuthState, String?>(
                      selector: (s) => s.inviteStatus == LoadStatus.failure
                          ? s.errorText
                          : null,
                      builder: (context, error) => AppField(
                        label: "Code reçu de l'administrateur",
                        hint:
                            error ??
                            (data.establishment == null
                                ? 'Connectez ce téléphone à Internet pour la première activation.'
                                : 'Majuscules et chiffres, sans espace.'),
                        error: error != null,
                        child: OtpField(
                          initialValue: widget.initialCode,
                          onChanged: (code) => context.read<AuthBloc>().add(
                            AuthInviteChanged(code),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                BlocBuilder<AuthBloc, AuthState>(
                  buildWhen: (a, b) => a.inviteStatus != b.inviteStatus,
                  builder: (context, state) =>
                      state.inviteStatus == LoadStatus.failure
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimens.space16,
                          ),
                          child: AppButton(
                            label: 'Réessayer',
                            style: AppButtonStyle.secondary,
                            onPressed: () => context.read<AuthBloc>().add(
                              const AuthInviteRetried(),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                if (account != null) ...[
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
                          if (establishment != null)
                            EstablishmentBanner(
                              name: establishment.name,
                              detail: establishment.place,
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
                                      [
                                        account.roleLabel,
                                        if (account.serviceName.isNotEmpty)
                                          account.serviceName,
                                      ].join(' · '),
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
              ],
            ),
          );
        },
      ),
    );
  }
}
