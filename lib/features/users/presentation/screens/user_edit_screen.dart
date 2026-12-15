import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/users/presentation/widgets/staff_assignment_fields.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_action_listener.dart';
import 'package:lopitalo/features/users/presentation/widgets/users_builder.dart';

/// Change le rôle et les services du membre affiché, préremplis avec ses
/// valeurs actuelles.
class UserEditScreen extends StatefulWidget {
  const UserEditScreen({super.key});

  /// Valeur passée en `extra` de la route du formulaire pour l'ouvrir en
  /// modification plutôt qu'en création.
  static const routeExtra = 'staff-edit';

  @override
  State<UserEditScreen> createState() => _UserEditScreenState();
}

class _UserEditScreenState extends State<UserEditScreen> {
  // Saisie (état visuel) : envoyée au bloc par « Enregistrer ».
  int? _role;
  Set<int>? _services;

  @override
  Widget build(BuildContext context) {
    return UsersActionListener(
      onSuccess: (state) {
        if (state.action == UsersAction.assignment) context.pop();
      },
      child: UsersBuilder(
        builder: (context, data) {
          final m = data.selected;
          final role =
              _role ??
              (m.roleIds.isEmpty ? -1 : data.roleIds.indexOf(m.roleIds.first));
          final services = _services ??= {
            for (final id in m.unitIds)
              if (data.serviceIds.contains(id)) data.serviceIds.indexOf(id),
          };
          return AppPage(
            topBar: AppTopBar(
              title: 'Rôle et services',
              subtitle: m.name,
              leading: TopBarLeading.close,
            ),
            footer: FormFooter(
              children: [
                BlocSelector<UsersBloc, UsersState, bool>(
                  selector: (s) => s.actionStatus == LoadStatus.loading,
                  builder: (context, busy) => AppButton(
                    label: 'Enregistrer les changements',
                    isLoading: busy,
                    onPressed: busy || role < 0
                        ? null
                        : () => context.read<UsersBloc>().add(
                            UsersAssignmentUpdated(data.roleIds[role], {
                              for (final i in services) data.serviceIds[i],
                            }),
                          ),
                  ),
                ),
              ],
            ),
            body: CenteredContent(
              child: ListView(
                children: [
                  FormStack(
                    children: [
                      Text(
                        'Le rôle décide de ce que ${m.name} peut faire dans '
                        "l'application. Les services décident des patients "
                        'visibles.',
                        style: context.text.subtitle,
                      ),
                      StaffRoleField(
                        roles: data.roles,
                        selected: role,
                        hint: 'Un seul rôle par compte',
                        onSelected: (i) => setState(() => _role = i),
                      ),
                      StaffServicesField(
                        services: data.services,
                        selected: services,
                        hint:
                            'Aucun service choisi : accès à tous les services',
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
