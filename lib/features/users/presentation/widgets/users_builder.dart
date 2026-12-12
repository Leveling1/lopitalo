import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';

/// Construit un écran du personnel dès que ses données sont lues.
class UsersBuilder extends StatelessWidget {
  const UsersBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, StaffData data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<UsersBloc, UsersState, StaffData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<UsersBloc>().add(const UsersRequested()),
        builder: builder,
      );
}
