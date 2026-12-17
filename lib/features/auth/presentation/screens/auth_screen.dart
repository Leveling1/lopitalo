import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/buttons/link_prompt.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/access_builder.dart';
import 'package:lopitalo/features/auth/presentation/widgets/login_desktop_view.dart';
import 'package:lopitalo/features/auth/presentation/widgets/login_brand_bar.dart';
import 'package:lopitalo/features/auth/presentation/widgets/login_form.dart';
import 'package:lopitalo/features/auth/presentation/widgets/sign_in_listener.dart';

/// Connexion du personnel (code de l'établissement, nom, mot de passe) ou du
/// créateur de l'établissement (e-mail, mot de passe).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(const AuthRequested());
  }

  @override
  Widget build(BuildContext context) {
    final desktop = AppLayout.of(context).isDesktop;
    return AppPage(
      topBar: desktop ? null : const LoginBrandBar(),
      body: SignInListener(
        child: AccessBuilder(
          builder: (context, data) => desktop
              ? LoginDesktopView(
                  data: data,
                  onSubmit: (id, pw, code) => _signIn(context, id, pw, code),
                )
              : _PhoneLogin(data: data),
        ),
      ),
    );
  }
}

void _signIn(
  BuildContext context,
  String identifier,
  String password,
  String? code,
) => context.read<AuthBloc>().add(
  AuthSignInRequested(identifier, password, establishmentCode: code),
);

class _PhoneLogin extends StatelessWidget {
  const _PhoneLogin({required this.data});

  final AccessContext data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return CustomScrollView(
      // Le formulaire défile si la hauteur manque ; l'étiquette
      // « Hors ligne » reste en bas quand il y a de la place.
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
                key: ValueKey(data.lastIdentifier),
                title: Text('Connexion', style: t.headlineSmall),
                establishmentCode: data.establishment?.code ?? '',
                initialIdentifier: data.lastIdentifier,
                ownerDevice: data.lastIsOwner,
                onSubmit: (id, pw, code) => _signIn(context, id, pw, code),
                onInvite: () => context.push(AppRoutes.join),
                footer: LinkPrompt(
                  question: 'Nouvel établissement ?',
                  label: 'Inscrire mon établissement',
                  onPressed: () => context.push(AppRoutes.register),
                ),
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
                  label: 'Fonctionne aussi hors ligne',
                  icon: AppIcons.wifiOff,
                  style: AppTagStyle.tinted,
                ),
              ),
            ),
          ),
        ),
      ],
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
