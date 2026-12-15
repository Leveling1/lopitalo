import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/users/presentation/screens/user_edit_screen.dart';

/// Actions sur le compte d'un membre : nouveau code, rôle, suspension.
/// [onBeforeAction] ferme la feuille quand les actions y sont affichées.
class StaffAccountActions extends StatelessWidget {
  const StaffAccountActions({
    super.key,
    required this.member,
    this.onBeforeAction,
  });

  final StaffMember member;
  final VoidCallback? onBeforeAction;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<UsersBloc>();
    final router = GoRouter.of(context);
    // Contexte qui reste monté après la fermeture d'une feuille.
    final pageContext = Navigator.of(context).context;
    void run(VoidCallback action) {
      onBeforeAction?.call();
      action();
    }

    Future<void> suspend() async {
      final confirmed = await SuspendAccountSheet.show(pageContext, member);
      if (confirmed) bloc.add(const UsersSuspensionToggled());
    }

    return DividedColumn(
      children: [
        BlocSelector<UsersBloc, UsersState, bool>(
          selector: (s) => s.actionStatus == LoadStatus.loading,
          builder: (context, busy) => _Action(
            icon: AppIcons.qrCode,
            label: busy
                ? 'Préparation du code…'
                : member.isPending
                ? "Créer un nouveau code d'activation"
                : 'Réinitialiser le mot de passe',
            onTap: busy
                ? null
                : () => run(() => bloc.add(const UsersCodeIssued())),
          ),
        ),
        _Action(
          icon: AppIcons.edit,
          label: 'Changer le rôle ou les services',
          detail: member.line,
          onTap: () => run(
            () => router.push(
              AppRoutes.userNew,
              extra: UserEditScreen.routeExtra,
            ),
          ),
        ),
        _Action(
          icon: AppIcons.lock,
          label: member.isDisabled
              ? 'Réactiver le compte'
              : 'Suspendre le compte',
          danger: !member.isDisabled,
          // Suspendre demande une confirmation ; réactiver est immédiat.
          onTap: () => run(
            member.isDisabled
                ? () => bloc.add(const UsersSuspensionToggled())
                : suspend,
          ),
        ),
      ],
    );
  }
}

/// Feuille ouverte par les trois points de la fiche d'un membre.
class StaffAccountSheet extends StatelessWidget {
  const StaffAccountSheet({super.key, required this.member});

  final StaffMember member;

  static Future<void> show(BuildContext context, StaffMember member) {
    final bloc = context.read<UsersBloc>();
    return showAppSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: StaffAccountSheet(member: member),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    children: [
      Text(member.name, style: context.text.titleLarge),
      StaffAccountActions(
        member: member,
        onBeforeAction: () => Navigator.of(context).pop(),
      ),
    ],
  );
}

/// Confirmation avant de suspendre un compte. Renvoie `true` si confirmé.
class SuspendAccountSheet extends StatelessWidget {
  const SuspendAccountSheet({super.key, required this.member});

  final StaffMember member;

  static Future<bool> show(BuildContext context, StaffMember member) async =>
      await showAppSheet<bool>(
        context: context,
        builder: (_) => SuspendAccountSheet(member: member),
      ) ??
      false;

  @override
  Widget build(BuildContext context) => AppSheet(
    children: [
      Text('Suspendre le compte ?', style: context.text.titleLarge),
      Text(
        '${member.name} ne pourra plus se connecter ni saisir de données. '
        'Ses saisies passées restent dans les dossiers. Vous pourrez '
        'réactiver le compte plus tard.',
        style: context.text.subtitle,
      ),
      SheetActions(
        children: [
          AppButton(
            label: 'Annuler',
            style: AppButtonStyle.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          AppButton(
            label: 'Suspendre',
            style: AppButtonStyle.danger,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    ],
  );
}

/// Action sur le compte ; [danger] : en rouge, sans chevron.
class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
    this.detail,
  });

  final AppIcons icon;
  final String label;

  /// Valeur actuelle, sous le libellé (« Infirmier · Chirurgie »).
  final String? detail;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = danger ? p.urgent : p.ink;
    return ListRow(
      minHeight: AppDimens.examRowHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
      leading: AppIcon(icon, color: color),
      title: label,
      subtitle: detail,
      titleStyle: context.text.tableCellBold.copyWith(color: color),
      chevron: !danger,
      onTap: onTap,
    );
  }
}
