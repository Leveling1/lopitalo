import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';

/// Suit les actions sur les comptes : [onSuccess] si elle réussit, message
/// sinon.
class UsersActionListener extends StatelessWidget {
  const UsersActionListener({super.key, required this.child, this.onSuccess});

  final Widget child;
  final void Function(UsersState state)? onSuccess;

  @override
  Widget build(BuildContext context) => BlocListener<UsersBloc, UsersState>(
    listenWhen: (a, b) => a.actionStatus != b.actionStatus,
    listener: (context, state) {
      if (state.actionStatus == LoadStatus.success) {
        onSuccess?.call(state);
      } else if (state.actionStatus == LoadStatus.failure) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(state.actionFailure?.message ?? '')),
          );
      }
    },
    child: child,
  );
}
