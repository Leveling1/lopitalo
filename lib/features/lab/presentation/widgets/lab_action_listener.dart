import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';

/// Suit les actions du laboratoire : [onSuccess] si l'une d'[actions]
/// réussit, message sinon.
class LabActionListener extends StatelessWidget {
  const LabActionListener({
    super.key,
    required this.actions,
    required this.child,
    this.onSuccess,
  });

  final Set<LabAction> actions;
  final Widget child;
  final VoidCallback? onSuccess;

  @override
  Widget build(BuildContext context) => BlocListener<LabBloc, LabState>(
    listenWhen: (a, b) =>
        a.actionStatus != b.actionStatus && actions.contains(b.action),
    listener: (context, state) {
      if (state.actionStatus == LoadStatus.success) {
        onSuccess?.call();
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
