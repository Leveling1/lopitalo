import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/brand/app_wordmark.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/illustrations/ill_beds.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/presentation/widgets/login_form.dart';

/// Connexion sur ordinateur : aplat bleu ciel et illustration à gauche,
/// formulaire à droite.
class LoginDesktopView extends StatelessWidget {
  const LoginDesktopView({
    super.key,
    required this.data,
    required this.onSubmit,
  });

  final AccessContext data;
  final LoginSubmit onSubmit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Container(
            color: p.brand,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space64,
              vertical: AppDimens.space56,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppWordmark(
                  size: AppDimens.wordmarkLoginDesktop,
                  onDark: true,
                ),
                const Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: BedsIllustration(
                        scale: AppDimens.illScaleLogin,
                        halo: false,
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppDimens.loginTextMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Le suivi des patients hospitalisés, pour toute '
                        "l'équipe.",
                        style: t.display,
                      ),
                      const SizedBox(height: AppDimens.space16),
                      Text(
                        'Médecins, infirmiers, laborantins et direction voient '
                        'les mêmes informations, même sans réseau.',
                        style: t.bodyLarge.copyWith(color: p.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: SizedBox(
                width: AppDimens.loginFormWidth,
                child: LoginForm(
                  key: ValueKey(data.lastIdentifier),
                  title: Text('Connexion', style: t.headlineMedium),
                  gap: AppDimens.space18,
                  centerNote: false,
                  establishmentCode: data.establishment?.code ?? '',
                  initialIdentifier: data.lastIdentifier,
                  ownerDevice: data.lastIsOwner,
                  onSubmit: onSubmit,
                  onInvite: () => context.push(AppRoutes.join),
                  footer: Container(
                    padding: const EdgeInsets.only(top: AppDimens.space18),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: p.line,
                          width: AppDimens.borderThin,
                        ),
                      ),
                    ),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppDimens.space8,
                      children: [
                        Text('Nouvel établissement ?', style: t.subtitle),
                        AppLinkButton(
                          label: 'Inscrire mon établissement',
                          dense: true,
                          onPressed: () => context.push(AppRoutes.register),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
