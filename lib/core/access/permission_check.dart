import '../errors/app_failures.dart';
import '../errors/failure.dart';
import 'current_account.dart';

/// Vérifications de droits faites par les use cases, avant toute lecture
/// ou écriture.
extension PermissionCheck on CurrentAccountHolder {
  /// `null` si le compte connecté a au moins une des [codes].
  Failure? deniedUnless(Set<String> codes) {
    final account = valueOrNull;
    if (account == null) {
      return const PermissionFailure("Personne n'est connecté.");
    }
    if (!codes.any(account.can)) return const PermissionFailure();
    return null;
  }
}
