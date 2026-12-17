/// Installe dans la base locale vierge la copie d'un établissement que le
/// serveur vient de créer, **avec les identifiants du serveur**.
///
/// Sans ces identifiants, le téléphone et le serveur parleraient de deux
/// établissements différents : rien ne se synchroniserait et aucune invitation
/// ne pourrait être publiée.
abstract interface class OwnerCopyInstaller {
  /// Établissement et compte du propriétaire décrits par la copie.
  ({String establishmentId, String accountId}) identify(
    Map<String, dynamic> copy,
  );

  /// À appeler dans une transaction, une fois l'appareil rattaché.
  Future<void> install(
    Map<String, dynamic> copy, {
    required String deviceId,
    required String passwordHash,
  });
}
