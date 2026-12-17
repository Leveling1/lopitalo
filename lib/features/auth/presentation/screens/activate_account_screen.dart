import 'package:lopitalo/core/enums/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/steps_bar.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/access_builder.dart';
import 'package:lopitalo/features/auth/presentation/widgets/password_rule_row.dart';
import 'package:lopitalo/features/auth/presentation/widgets/sign_in_listener.dart';

/// Activer son compte : identifiant choisi par l'administrateur, nouveau mot
/// de passe et ses règles.
class ActivateAccountScreen extends StatefulWidget {
  const ActivateAccountScreen({super.key});

  @override
  State<ActivateAccountScreen> createState() => _ActivateAccountScreenState();
}

class _ActivateAccountScreenState extends State<ActivateAccountScreen> {
  // Champs saisis (état visuel).
  String _password = '';
  String _confirmation = '';

  void _activate() => context.read<AuthBloc>().add(
    AuthActivationRequested(_password, _confirmation),
  );

  @override
  Widget build(BuildContext context) {
    return AppPage(
      topBar: const AppTopBar(
        title: 'Activer mon compte',
        subtitle: 'Étape 2 sur 2',
        leading: TopBarLeading.back,
      ),
      footer: FormFooter(
        children: [
          BlocSelector<AuthBloc, AuthState, bool>(
            selector: (s) => s.signInStatus == LoadStatus.loading,
            builder: (context, busy) => AppButton(
              isLoading: busy,
              label: 'Activer mon compte',
              onPressed: _activate,
            ),
          ),
        ],
      ),
      body: SignInListener(
        child: AccessBuilder(
          builder: (context, data) => CenteredContent(
            child: ListView(
              children: [
                const StepsBar(total: 2, done: 2),
                FormStack(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.space16,
                    AppDimens.space20,
                    AppDimens.space16,
                    AppDimens.space16,
                  ),
                  children: [
                    AppField(
                      label: 'Identifiant',
                      hint:
                          'Vos nom, postnom et prénom, tels que '
                          "l'administrateur les a enregistrés.",
                      child: AppInput(
                        initialValue: data.invitedAccount?.identifier ?? '',
                        look: AppInputLook.readOnly,
                      ),
                    ),
                    AppField(
                      label: 'Nouveau mot de passe',
                      child: AppInput(
                        obscure: true,
                        onChanged: (v) {
                          _password = v;
                          context.read<AuthBloc>().add(
                            AuthNewPasswordChanged(v),
                          );
                        },
                      ),
                    ),
                    PasswordRules(rules: data.passwordRules),
                    BlocSelector<AuthBloc, AuthState, String?>(
                      selector: (s) => s.errorText,
                      builder: (context, error) => AppField(
                        label: 'Confirmer le mot de passe',
                        hint: error,
                        error: error != null,
                        child: AppInput(
                          placeholder: 'Saisir à nouveau',
                          obscure: true,
                          showObscureToggle: false,
                          onChanged: (v) => _confirmation = v,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
