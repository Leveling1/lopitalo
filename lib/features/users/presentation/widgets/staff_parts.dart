import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/data/app_avatar.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/key_value_list.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/status_dot.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';

/// Membre du personnel : nom, rôle et services, état du compte.
class MemberRow extends StatelessWidget {
  const MemberRow({super.key, required this.member, this.highlighted = false});

  final StaffMember member;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => ListRow(
    minHeight: AppDimens.taskRowHeight,
    highlighted: highlighted,
    leading: AppAvatar(initials: member.initials),
    titleWidget: Text(
      member.name,
      style: context.text.item,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    subtitleWidget: Text(
      member.line,
      style: context.text.subtitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: StatusDot(label: member.status, tone: member.tone),
    onTap: () {
      context.read<UsersBloc>().add(UsersMemberSelected(member.id));
      context.push(AppRoutes.userDetail);
    },
  );
}

/// Liste du personnel.
class MemberList extends StatelessWidget {
  const MemberList({
    super.key,
    required this.staff,
    this.highlightFirst = false,
  });

  final List<StaffMember> staff;
  final bool highlightFirst;

  @override
  Widget build(BuildContext context) => DividedColumn(
    children: [
      for (final (i, m) in staff.indexed)
        MemberRow(member: m, highlighted: highlightFirst && i == 0),
    ],
  );
}

/// Fiche d'un membre à droite de la liste : état, infos, activité du jour.
class MemberDetail extends StatelessWidget {
  const MemberDetail({super.key, required this.data});

  final StaffData data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final m = data.selected;
    final children = <Widget>[
      Row(
        children: [
          AppAvatar(initials: m.initials, size: AppAvatarSize.large),
          const SizedBox(width: AppDimens.space16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name, style: t.headlineSmall),
                StatusDot(label: data.selectedStatus, tone: m.tone),
              ],
            ),
          ),
        ],
      ),
      KeyValueList(
        items: [for (final (k, v) in data.selectedFacts) KeyValue(k, v)],
      ),
      AppCard(
        style: AppCardStyle.outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(data.activityTitle, style: t.item),
            const SizedBox(height: AppDimens.space6),
            Text(data.activity, style: t.subtitle),
            AppLinkButton(
              label: "Voir dans l'historique",
              dense: true,
              onPressed: () => context.push(AppRoutes.audit),
            ),
          ],
        ),
      ),
      Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Modifier',
              style: AppButtonStyle.secondary,
              onPressed: () => context.push(AppRoutes.userNew),
            ),
          ),
          const SizedBox(width: AppDimens.space12),
          Expanded(
            child: AppButton(
              label: m.isDisabled ? 'Réactiver' : 'Suspendre',
              style: m.isDisabled
                  ? AppButtonStyle.secondary
                  : AppButtonStyle.danger,
              onPressed: () =>
                  context.read<UsersBloc>().add(const UsersSuspensionToggled()),
            ),
          ),
        ],
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(AppDimens.space24),
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0) const SizedBox(height: AppDimens.space20),
          c,
        ],
      ],
    );
  }
}

/// Personnel en tableau (ordinateur).
class StaffTable extends StatelessWidget {
  const StaffTable({super.key, required this.staff, this.selectedId});

  final List<StaffMember> staff;

  /// Membre surligné (affiché à droite).
  final String? selectedId;

  @override
  Widget build(BuildContext context) => AppTable(
    columns: const [
      AppTableColumn('Nom', flex: 1.6),
      AppTableColumn('Rôle', flex: 1),
      AppTableColumn('Service', flex: 1.2),
      AppTableColumn('État', flex: 1),
    ],
    rows: [
      for (final m in staff)
        AppTableRow(
          [
            Row(
              children: [
                AppAvatar(initials: m.initials, size: AppAvatarSize.small),
                const SizedBox(width: AppDimens.space10),
                Flexible(child: AppTableText(m.name, bold: true)),
              ],
            ),
            AppTableText(m.role),
            AppTableText(m.service),
            StatusDot(label: m.status, tone: m.tone),
          ],
          highlighted: m.id == selectedId,
          onTap: () => context.read<UsersBloc>().add(UsersMemberSelected(m.id)),
        ),
    ],
  );
}

/// Nombre de comptes par rôle : un petit tableau se lit mieux que des barres.
class RolesTable extends StatelessWidget {
  const RolesTable({super.key, required this.rows});

  final List<(String, int, int)> rows;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: AppDimens.rolesTableWidth),
    child: AppTable(
      columns: const [
        AppTableColumn('Rôle', flex: 1),
        AppTableColumn('Comptes', alignEnd: true),
        AppTableColumn('À activer', alignEnd: true),
      ],
      rows: [
        for (final (role, n, pending) in rows)
          AppTableRow([
            AppTableText(role, bold: true),
            AppTableText('$n', mono: true, bold: true),
            AppTableText(
              pending == 0 ? '—' : '$pending',
              mono: true,
              bold: true,
            ),
          ]),
      ],
    ),
  );
}
