import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/filter_choice_sheet.dart';
import '../../domain/usecases/filter_staff.dart';
import '../bloc/users_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'staff_parts.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';

class StaffFilters extends StatelessWidget {
  const StaffFilters({super.key, required this.labels, this.extra = true});
  final List<String> labels;
  final bool extra;

  @override
  Widget build(BuildContext context) => BlocBuilder<UsersBloc, UsersState>(
    builder: (context, state) => ChipWrap(
      children: [
        for (final (index, label) in labels.indexed)
          AppChip(
            label: label,
            selected: state.staffStatus == StaffStatusFilter.values[index],
            onTap: () => context.read<UsersBloc>().add(
              UsersFiltersChanged(status: StaffStatusFilter.values[index]),
            ),
          ),
        if (extra) ...[
          AppChip(
            label: state.role.isEmpty ? 'Rôle' : state.role,
            icon: AppIcons.filter,
            selected: state.role.isNotEmpty,
            onTap: () async {
              final bloc = context.read<UsersBloc>();
              final role = await showFilterChoiceSheet(
                context: context,
                title: 'Rôle',
                choices: state.data!.roles,
                selected: state.role,
              );
              if (role != null && !bloc.isClosed) {
                bloc.add(UsersFiltersChanged(role: role));
              }
            },
          ),
          AppChip(
            label: state.service.isEmpty ? 'Service' : state.service,
            selected: state.service.isNotEmpty,
            onTap: () async {
              final bloc = context.read<UsersBloc>();
              final service = await showFilterChoiceSheet(
                context: context,
                title: 'Service',
                choices: state.data!.services,
                selected: state.service,
              );
              if (service != null && !bloc.isClosed) {
                bloc.add(UsersFiltersChanged(service: service));
              }
            },
          ),
        ],
      ],
    ),
  );
}

class FilteredStaffList extends StatelessWidget {
  const FilteredStaffList({super.key, this.highlightFirst = false});
  final bool highlightFirst;

  @override
  Widget build(BuildContext context) => BlocBuilder<UsersBloc, UsersState>(
    builder: (context, state) => state.visibleStaff.isEmpty
        ? const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(AppDimens.space24),
              child: Text('Aucune personne ne correspond aux filtres.'),
            ),
          )
        : SliverList.builder(
            itemCount: state.visibleStaff.length,
            itemBuilder: (context, index) => DividedColumn(
              children: [
                if (index > 0) const SizedBox.shrink(),
                MemberRow(
                  member: state.visibleStaff[index],
                  highlighted: highlightFirst && index == 0,
                ),
              ],
            ),
          ),
  );
}
