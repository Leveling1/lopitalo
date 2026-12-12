import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_loading.dart';

/// Construit un écran dès que les données de son bloc sont lues ; sinon
/// affiche le chargement, ou l'erreur avec « Réessayer ».
class DataBuilder<B extends StateStreamable<S>, S, T> extends StatelessWidget {
  const DataBuilder({
    super.key,
    required this.select,
    required this.failed,
    required this.onRetry,
    required this.builder,
  });

  /// Données lues dans l'état (null tant qu'elles ne sont pas prêtes).
  final T? Function(S state) select;
  final bool Function(S state) failed;
  final void Function(BuildContext context) onRetry;
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<B, S>(
      buildWhen: (a, b) => select(a) != select(b) || failed(a) != failed(b),
      builder: (context, state) {
        final data = select(state);
        if (data != null) return builder(context, data);
        if (failed(state)) {
          return AppErrorView(onRetry: () => onRetry(context));
        }
        return const AppLoading();
      },
    );
  }
}
