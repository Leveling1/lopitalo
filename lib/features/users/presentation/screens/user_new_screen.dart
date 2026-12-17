import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_phone_input.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/users/presentation/screens/user_edit_screen.dart';
import 'package:lopitalo/features/users/presentation/widgets/staff_assignment_fields.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_action_listener.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_builder.dart';
import 'package:lopitalo/core/routes/page_location.dart';

/// Créer un compte : rôles et services de l'établissement.
class UserNewScreen extends StatefulWidget {
  const UserNewScreen({super.key});

  @override
  State<UserNewScreen> createState() => _UserNewScreenState();
}

class _UserNewScreenState extends State<UserNewScreen> {
  // Saisie (état visuel) : envoyée au bloc par « Créer et inviter ».
  int? _role;
  Set<int>? _services;
  String _lastName = '';
  String _middleName = '';
  String _firstName = '';
  String? _phone;

  void _create(StaffData data, int role, Set<int> services) =>
      context.read<UsersBloc>().add(
        UsersAccountCreated(
          NewStaff(
            lastName: _lastName,
            middleName: _middleName,
            firstName: _firstName,
            phone: _phone,
            roleId: data.roleIds.isEmpty ? '' : data.roleIds[role],
            unitIds: {for (final i in services) data.serviceIds[i]},
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // Même route, ouverte depuis la fiche : modification du compte affiché.
    if (context.pageExtra == UserEditScreen.routeExtra) {
      return const UserEditScreen();
    }
    return UsersActionListener(
      onSuccess: (state) {
        if (state.action == UsersAction.create && state.issued != null) {
          context.pushReplacement(AppRoutes.userActivation);
        }
      },
      child: UsersBuilder(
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
                BlocSelector<UsersBloc, UsersState, bool>(
                  selector: (s) => s.actionStatus == LoadStatus.loading,
                  builder: (context, busy) => AppButton(
                    label: 'Créer et inviter',
                    isLoading: busy,
                    onPressed: busy
                        ? null
                        : () => _create(data, role, services),
                  ),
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
                          child: AppInput(onChanged: (v) => _lastName = v),
                        ),
                        right: AppField(
                          label: 'Postnom',
                          child: AppInput(onChanged: (v) => _middleName = v),
                        ),
                      ),
                      AppField(
                        label: 'Prénom',
                        hint:
                            'Nom, postnom et prénom forment son identifiant '
                            'de connexion.',
                        child: AppInput(onChanged: (v) => _firstName = v),
                      ),
                      AppField(
                        label: 'Téléphone',
                        hint: "Pour envoyer l'invitation",
                        child: AppPhoneInput(
                          onChanged: (p) => _phone = p?.international,
                        ),
                      ),
                      StaffRoleField(
                        roles: data.roles,
                        selected: role,
                        onSelected: (i) => setState(() => _role = i),
                      ),
                      StaffServicesField(
                        services: data.services,
                        selected: services,
                        onToggled: (i) => setState(
                          () => services.contains(i)
                              ? services.remove(i)
                              : services.add(i),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
