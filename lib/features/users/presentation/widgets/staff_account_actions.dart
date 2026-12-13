import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';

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
    void run(VoidCallback action) {
      onBeforeAction?.call();
      action();
    }

    return DividedColumn(
      children: [
        _Action(
          icon: AppIcons.qrCode,
          label: member.isPending
              ? "Créer un nouveau code d'activation"
              : 'Réinitialiser le mot de passe',
          onTap: () => run(() => bloc.add(const UsersCodeIssued())),
        ),
        _Action(
          icon: AppIcons.edit,
          label: 'Modifier le rôle et les services',
          onTap: () => run(() => router.push(AppRoutes.userNew)),
        ),
        _Action(
          icon: AppIcons.lock,
          label: member.isDisabled
              ? 'Réactiver le compte'
              : 'Suspendre le compte',
          danger: !member.isDisabled,
          onTap: () => run(() => bloc.add(const UsersSuspensionToggled())),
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

/// Action sur le compte ; [danger] : en rouge, sans chevron.
class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onTap;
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
      titleStyle: context.text.tableCellBold.copyWith(color: color),
      chevron: !danger,
      onTap: onTap,
    );
  }
}
