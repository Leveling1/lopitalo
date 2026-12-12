import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/steps_bar.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/auth/presentation/widgets/access_builder.dart';
import 'package:lopitalo/features/auth/presentation/widgets/password_rule_row.dart';

/// Activer son compte : identifiant choisi par l'administrateur, nouveau mot
/// de passe et ses règles.
class ActivateAccountScreen extends StatelessWidget {
  const ActivateAccountScreen({super.key});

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
          AppButton(
            label: 'Activer mon compte',
            onPressed: () => context.go(AppRoutes.auth),
          ),
        ],
      ),
      body: AccessBuilder(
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
                    hint: "Choisi par l'administrateur.",
                    child: AppInput(
                      initialValue: data.invitedAccount.identifier,
                      mono: true,
                      look: AppInputLook.readOnly,
                    ),
                  ),
                  const AppField(
                    label: 'Nouveau mot de passe',
                    child: AppInput(initialValue: '••••••••••', obscure: true),
                  ),
                  PasswordRules(rules: data.passwordRules),
                  const AppField(
                    label: 'Confirmer le mot de passe',
                    child: AppInput(
                      placeholder: 'Saisir à nouveau',
                      obscure: true,
                      showObscureToggle: false,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
