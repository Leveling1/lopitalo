import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_routes.dart';
import '../../session/session.dart';
import '../../session/session_cubit.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_button.dart';
import '../data/action_row.dart';
import '../data/list_row.dart';
import '../data/app_avatar.dart';
import '../data/establishment_banner.dart';
import '../forms/toggles.dart';
import '../icons/app_icon.dart';
import 'app_sheet.dart';
import 'sheet_actions.dart';

/// Feuille « Compte » : établissement, service affiché, verrouillage et
/// déconnexion.
class AccountSheet extends StatelessWidget {
  const AccountSheet({super.key});

  static Future<void> show(BuildContext context) => showAppSheet<void>(
    context: context,
    builder: (_) => const AccountSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return BlocBuilder<SessionCubit, Session?>(
      builder: (context, session) {
        if (session == null) return const SizedBox.shrink();
        void leave(String route) {
          Navigator.of(context).pop();
          context.go(route);
        }

        // Verrouiller : le verrou du téléphone rouvrira la session.
        // Déconnexion : le mot de passe sera redemandé.
        Future<void> close({required bool lock}) async {
          final cubit = context.read<SessionCubit>();
          final router = GoRouter.of(context);
          Navigator.of(context).pop();
          await (lock ? cubit.lock() : cubit.signOut());
          router.go(lock ? AppRoutes.pin : AppRoutes.auth);
        }

        return AppSheet(
          children: [
            Row(
              children: [
                AppAvatar(
                  initials: session.initials,
                  size: AppAvatarSize.large,
                ),
                const SizedBox(width: AppDimens.space14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(session.fullName, style: t.titleLarge),
                      Text(session.roleLabel, style: t.subtitle),
                    ],
                  ),
                ),
              ],
            ),
            EstablishmentBanner(
              name: session.establishmentName,
              detail: "Changer d'établissement",
              chevron: true,
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push(AppRoutes.join);
              },
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppDimens.space4),
              child: Text('Service affiché', style: t.item),
            ),
            Column(
              children: [
                for (final service in session.serviceOptions)
                  RadioRow(
                    label: service,
                    selected: service == session.serviceName,
                    onTap: () =>
                        context.read<SessionCubit>().selectService(service),
                  ),
              ],
            ),
            DividedColumn(
              children: [
                ActionRow(
                  icon: AppIcons.settings,
                  label: 'Paramètres',
                  onTap: () => leave(AppRoutes.settings),
                ),
                ActionRow(
                  icon: AppIcons.sync,
                  label: 'Synchronisation',
                  onTap: () => leave(AppRoutes.sync),
                ),
              ],
            ),
            SheetActions(
              children: [
                AppButton(
                  label: 'Verrouiller',
                  icon: AppIcons.lock,
                  style: AppButtonStyle.secondary,
                  onPressed: () => close(lock: true),
                ),
                AppButton(
                  label: 'Déconnexion',
                  icon: AppIcons.logout,
                  style: AppButtonStyle.secondary,
                  onPressed: () => close(lock: false),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
