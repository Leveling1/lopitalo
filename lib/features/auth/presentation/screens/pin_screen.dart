import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/data/app_avatar.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/access_builder.dart';
import 'package:lopitalo/features/auth/presentation/widgets/sign_in_listener.dart';

/// Reprendre après une mise en veille : le verrou du téléphone (code,
/// schéma, empreinte ou visage) rouvre la session. L'application n'a pas de
/// PIN à elle (docs/securite.md §4.4).
class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  @override
  void initState() {
    super.initState();
    // La fenêtre du téléphone s'ouvre d'elle-même.
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  void _unlock() {
    if (mounted) context.read<AuthBloc>().add(const AuthUnlockRequested());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppPage(
      body: SignInListener(
        child: AccessBuilder(
          builder: (context, data) {
            final user = data.lastUser;
            return CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.space16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppDimens.space32),
                        if (user != null) ...[
                          Center(
                            child: AppAvatar(
                              initials: user.initials,
                              size: AppAvatarSize.large,
                            ),
                          ),
                          const SizedBox(height: AppDimens.space12),
                          Text(
                            user.fullName,
                            style: t.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            '${user.establishmentName} · ${user.serviceName}',
                            style: t.subtitle,
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: AppDimens.space28),
                        BlocSelector<AuthBloc, AuthState, String?>(
                          selector: (s) => s.signInStatus == LoadStatus.failure
                              ? s.errorText
                              : null,
                          builder: (context, error) => Text(
                            error ??
                                'Utilisez le verrou de votre téléphone : '
                                    'code, schéma, empreinte ou visage.',
                            style: t.subtitle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: AppDimens.space20),
                        BlocSelector<AuthBloc, AuthState, bool>(
                          selector: (state) =>
                              state.signInStatus == LoadStatus.loading,
                          builder: (context, busy) => AppButton(
                            label: 'Déverrouiller',
                            isLoading: busy,
                            icon: AppIcons.lock,
                            expand: true,
                            onPressed: _unlock,
                          ),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppDimens.space12,
                          ),
                          child: AppLinkButton(
                            label: 'Utiliser mon mot de passe',
                            onPressed: () => context.go(AppRoutes.auth),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
