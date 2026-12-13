import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../access/app_access.dart';
import '../../session/session_cubit.dart';

/// Droits de la personne connectée, lus dans la session.
///
/// Les règles sont dans `core/access/app_access.dart` : un écran ne teste
/// jamais une permission lui-même.
extension AccessOf on BuildContext {
  /// La personne connectée peut faire [action]. À appeler dans `build` :
  /// le widget se reconstruit si les droits changent.
  bool allows(AppAction action) => select<SessionCubit, bool>(
    (cubit) => cubit.state?.allows(action) ?? false,
  );

  /// L'écran [location] (paramètres compris) peut s'ouvrir.
  bool canOpen(String location) {
    final path = Uri.parse(location).path;
    return select<SessionCubit, bool>(
      (cubit) => cubit.state?.access.allowsRoute(path) ?? false,
    );
  }
}

/// Affiche [child] seulement si la personne peut faire [action].
class AccessGate extends StatelessWidget {
  const AccessGate({
    super.key,
    required this.action,
    required this.child,
    this.otherwise = const SizedBox.shrink(),
  });

  final AppAction action;
  final Widget child;

  /// Affiché à la place, sans le droit.
  final Widget otherwise;

  @override
  Widget build(BuildContext context) =>
      context.allows(action) ? child : otherwise;
}
