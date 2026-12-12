import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_builder.dart';

/// Créer un compte : rôles et services de l'établissement.
class UserNewScreen extends StatefulWidget {
  const UserNewScreen({super.key});

  @override
  State<UserNewScreen> createState() => _UserNewScreenState();
}

class _UserNewScreenState extends State<UserNewScreen> {
  int? _role;
  Set<int>? _services;

  @override
  Widget build(BuildContext context) {
    return UsersBuilder(
      builder: (context, data) {
        final role = _role ?? data.role;
        final services = _services ??= {data.service};
        return AppPage(
          topBar: const AppTopBar(
            title: 'Nouveau compte',
            leading: TopBarLeading.close,
          ),
          footer: FormFooter(
            children: [
              AppButton(
                label: 'Créer et inviter',
                onPressed: () =>
                    context.pushReplacement(AppRoutes.userActivation),
              ),
            ],
          ),
          body: CenteredContent(
            child: ListView(
              children: [
                FormStack(
                  children: [
                    TwoColumns(
                      left: AppField(
                        label: 'Nom',
                        child: AppInput(initialValue: data.newLastName),
                      ),
                      right: AppField(
                        label: 'Prénom',
                        child: AppInput(initialValue: data.newFirstName),
                      ),
                    ),
                    AppField(
                      label: 'Téléphone',
                      hint: "Pour envoyer l'invitation",
                      child: AppInput(
                        initialValue: data.newPhone,
                        mono: true,
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                    AppField(
                      label: 'Rôle',
                      hint: 'Rôles définis par votre établissement',
                      child: ChipWrap(
                        children: [
                          for (final (i, r) in data.roles.indexed)
                            AppChip(
                              label: r,
                              selected: i == role,
                              onTap: () => setState(() => _role = i),
                            ),
                        ],
                      ),
                    ),
                    AppField(
                      label: 'Services',
                      child: ChipWrap(
                        children: [
                          for (final (i, s) in data.services.indexed)
                            AppChip(
                              label: s,
                              selected: services.contains(i),
                              icon: services.contains(i)
                                  ? AppIcons.check
                                  : null,
                              onTap: () => setState(
                                () => services.contains(i)
                                    ? services.remove(i)
                                    : services.add(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
