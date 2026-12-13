import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import '../../domain/repositories/local_sync_repository.dart';
import '../bloc/sync_bloc.dart';

class EnrollmentAccountsSheet extends StatefulWidget {
  const EnrollmentAccountsSheet({super.key});
  @override
  State<EnrollmentAccountsSheet> createState() =>
      _EnrollmentAccountsSheetState();
}

class _EnrollmentAccountsSheetState extends State<EnrollmentAccountsSheet> {
  @override
  void initState() {
    super.initState();
    context.read<SyncBloc>().add(
      const LocalSyncRequested(LocalSyncAction.listAccounts),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SyncBloc, SyncState>(
    builder: (context, state) => AppSheet(
      children: [
        Text('À qui appartient ce téléphone ?', style: context.text.titleLarge),
        Text('Seul ce compte pourra l’utiliser.', style: context.text.subtitle),
        if (state.message.isNotEmpty)
          Text(state.message, style: context.text.subtitle),
        SizedBox(
          height: AppDimens.syncAccountListHeight,
          child: ListView.builder(
            itemCount: state.accounts.length,
            itemBuilder: (context, index) => ListRow(
              title: state.accounts[index].name,
              onTap: () => Navigator.of(context).pop(state.accounts[index].id),
            ),
          ),
        ),
      ],
    ),
  );
}
