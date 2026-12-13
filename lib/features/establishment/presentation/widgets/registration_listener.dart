import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';

/// Suit la création de l'établissement : écran final si elle réussit,
/// message sinon.
///
/// Hors ligne, la vérification de l'e-mail (code envoyé par le serveur) est
/// sautée : elle sera demandée à la première connexion au serveur.
class RegistrationListener extends StatelessWidget {
  const RegistrationListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocListener<EstablishmentBloc, EstablishmentState>(
        listenWhen: (a, b) => a.submitStatus != b.submitStatus,
        listener: (context, state) {
          if (state.submitStatus == LoadStatus.success) {
            context.go(AppRoutes.registerDone);
          } else if (state.submitStatus == LoadStatus.failure) {
            final message = state.submitFailure?.message ?? '';
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(message)));
          }
        },
        child: child,
      );
}
