import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';

/// Construit un écran d'inscription dès que ses données sont lues.
class RegistrationBuilder extends StatelessWidget {
  const RegistrationBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, RegistrationDraft data) builder;

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<EstablishmentBloc, EstablishmentState>(
        listenWhen: (a, b) =>
            a.submitted != b.submitted || a.completed != b.completed,
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent == false) return;
          if (state.completed) {
            context.go(AppRoutes.registerDone);
          } else if (state.submitted) {
            context.push(AppRoutes.registerVerify);
          }
        },
      ),
    ],
    child: BlocSelector<EstablishmentBloc, EstablishmentState, bool>(
      selector: (state) => state.busy,
      builder: (context, busy) => AbsorbPointer(
        absorbing: busy,
        child:
            DataBuilder<
              EstablishmentBloc,
              EstablishmentState,
              RegistrationDraft
            >(
              select: (s) => s.data,
              failed: (s) => s.failure != null && s.data == null,
              onRetry: (c) => c.read<EstablishmentBloc>().add(
                const EstablishmentRequested(),
              ),
              builder: builder,
            ),
      ),
    ),
  );
}
