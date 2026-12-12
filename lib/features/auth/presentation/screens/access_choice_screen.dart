import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/brand/app_wordmark.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/buttons/link_prompt.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/lopitalo_logo.dart';
import 'package:lopitalo/features/auth/presentation/widgets/choice_card.dart';

/// Choix de départ : inscrire un établissement, ou rejoindre celui où l'on
/// travaille.
class AccessChoiceScreen extends StatelessWidget {
  const AccessChoiceScreen({super.key});

  static const _title = 'Par où commencer ?';
  static const _intro =
      "Choisissez ce qui vous correspond. Vous pourrez rejoindre d'autres "
      'établissements plus tard.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: ResponsiveLayout(
          phone: (context) => const _PhoneChoice(),
          tablet: (context) => const _LargeChoice(),
        ),
      ),
    );
  }
}

void _register(BuildContext context) => context.push(AppRoutes.register);

void _join(BuildContext context) => context.push(AppRoutes.join);

void _signIn(BuildContext context) => context.push(AppRoutes.auth);

class _PhoneChoice extends StatelessWidget {
  const _PhoneChoice();

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space16,
              AppDimens.space24,
              AppDimens.space16,
              AppDimens.space16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: LopitaloLogo(size: AppDimens.logoAccess),
                ),
                const SizedBox(height: AppDimens.space28),
                Text(AccessChoiceScreen._title, style: t.headlineMedium),
                const SizedBox(height: AppDimens.space8),
                Text(AccessChoiceScreen._intro, style: t.bodyLarge),
                const SizedBox(height: AppDimens.space28),
                ChoiceCard(
                  icon: AppIcons.hospital,
                  title: "J'inscris mon établissement",
                  onTap: () => _register(context),
                ),
                const SizedBox(height: AppDimens.space12),
                ChoiceCard(
                  icon: AppIcons.user,
                  title: 'Je travaille dans un établissement',
                  onTap: () => _join(context),
                ),
                const Spacer(),
                const SizedBox(height: AppDimens.space24),
                Center(
                  child: LinkPrompt(
                    question: 'Déjà un compte sur ce téléphone ?',
                    label: 'Se connecter',
                    onPressed: () => _signIn(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LargeChoice extends StatelessWidget {
  const _LargeChoice();

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.onboardingPaddingHTablet,
              AppDimens.space64,
              AppDimens.onboardingPaddingHTablet,
              AppDimens.space48,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: AppWordmark(size: AppDimens.wordmarkChoiceTablet),
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppDimens.formMaxWidth,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: AppDimens.space32),
                          Text(
                            AccessChoiceScreen._title,
                            style: t.display,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDimens.space12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: AppDimens.readableMaxWidth,
                            ),
                            child: Text(
                              AccessChoiceScreen._intro,
                              style: t.bodyLarge,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: AppDimens.space48),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: ChoiceCard(
                                    large: true,
                                    icon: AppIcons.hospital,
                                    title: "J'inscris mon établissement",
                                    linkLabel: "Inscrire l'établissement",
                                    onTap: () => _register(context),
                                  ),
                                ),
                                const SizedBox(width: AppDimens.space20),
                                Expanded(
                                  child: ChoiceCard(
                                    large: true,
                                    icon: AppIcons.user,
                                    title: 'Je travaille dans un établissement',
                                    linkLabel: 'Rejoindre mon équipe',
                                    onTap: () => _join(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppDimens.space32),
                        ],
                      ),
                    ),
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Déjà un compte sur cet appareil ?',
                      style: t.subtitle,
                    ),
                    AppLinkButton(
                      label: 'Se connecter',
                      onPressed: () => _signIn(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
