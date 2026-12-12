import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/brand/app_wordmark.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/access_builder.dart';
import 'package:lopitalo/features/auth/presentation/widgets/login_desktop_view.dart';
import 'package:lopitalo/features/auth/presentation/widgets/login_form.dart';
import 'package:lopitalo/features/auth/presentation/widgets/sign_in_listener.dart';

/// Connexion : l'établissement est affiché et peut être changé.
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final desktop = AppLayout.of(context).isDesktop;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: desktop ? p.background : p.brand,
        body: SignInListener(
          child: AccessBuilder(
            builder: (context, data) => desktop
                ? LoginDesktopView(
                    establishmentName: data.establishment.name,
                    identifier: data.desktopIdentifier,
                    onSubmit: (id) => _signIn(context, id),
                  )
                : _PhoneLogin(
                    establishmentName: data.establishment.name,
                    identifier: data.phoneIdentifier,
                  ),
          ),
        ),
      ),
    );
  }
}

void _signIn(BuildContext context, String identifier) =>
    context.read<AuthBloc>().add(AuthSignInRequested(identifier));

class _PhoneLogin extends StatelessWidget {
  const _PhoneLogin({
    required this.establishmentName,
    required this.identifier,
  });

  final String establishmentName;
  final String identifier;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: p.brand,
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space16,
              AppDimens.space32,
              AppDimens.space16,
              AppDimens.space28,
            ),
            alignment: Alignment.centerLeft,
            child: const AppWordmark(
              size: AppDimens.wordmarkLogin,
              onDark: true,
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: p.background,
              child: SafeArea(
                top: false,
                // Le formulaire défile si la hauteur manque ; l'étiquette
                // « Hors ligne » reste en bas quand il y a de la place.
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _Readable(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppDimens.space16,
                            AppDimens.space20,
                            AppDimens.space16,
                            AppDimens.space16,
                          ),
                          child: LoginForm(
                            title: Text('Connexion', style: t.headlineSmall),
                            establishmentName: establishmentName,
                            initialIdentifier: identifier,
                            onSubmit: (id) => _signIn(context, id),
                            onChangeEstablishment: () =>
                                context.push(AppRoutes.join),
                          ),
                        ),
                      ),
                    ),
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: _Readable(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              AppDimens.space16,
                              AppDimens.space0,
                              AppDimens.space16,
                              AppDimens.space12,
                            ),
                            child: AppTag(
                              label: 'Hors ligne · connexion possible',
                              icon: AppIcons.wifiOff,
                              style: AppTagStyle.tinted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Limite la largeur du contenu et le centre (tablette, ordinateur).
class _Readable extends StatelessWidget {
  const _Readable({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppDimens.readableMaxWidth),
      child: child,
    ),
  );
}
