import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';

/// Construit un écran d'accès dès que ses données sont lues.
class AccessBuilder extends StatelessWidget {
  const AccessBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AccessContext data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<AuthBloc, AuthState, AccessContext>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<AuthBloc>().add(const AuthRequested()),
        builder: builder,
      );
}
