import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/layout/search_results_page.dart';
import '../bloc/users_bloc.dart';
import '../widgets/staff_parts.dart';

class UserSearchScreen extends StatelessWidget {
  const UserSearchScreen({super.key});

  static Future<void> open(BuildContext context) async {
    final bloc = context.read<UsersBloc>();
    bloc.add(const UsersSearchChanged(''));
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BlocProvider.value(value: bloc, child: const UserSearchScreen()),
      ),
    );
    if (!bloc.isClosed) bloc.add(const UsersSearchChanged(''));
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<UsersBloc, UsersState>(
    builder: (context, state) => SearchResultsPage(
      placeholder: 'Rechercher une personne',
      onChanged: (query) =>
          context.read<UsersBloc>().add(UsersSearchChanged(query)),
      items: state.visibleStaff,
      emptyMessage: 'Aucune personne ne correspond à votre recherche.',
      itemBuilder: (context, member) => MemberRow(member: member),
    ),
  );
}
