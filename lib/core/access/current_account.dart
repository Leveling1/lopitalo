// Dart pur : partagé par le domaine de toutes les features.

/// Compte connecté : ce qu'il peut faire et où.
///
/// Les use cases le consultent avant d'écrire (docs/securite.md §5).
class CurrentAccount {
  const CurrentAccount({
    required this.accountId,
    required this.establishmentId,
    required this.permissions,
    required this.wholeEstablishment,
    required this.unitIds,
    this.isOwner = false,
  });

  final String accountId;
  final String establishmentId;
  final Set<String> permissions;

  /// Un de ses rôles couvre tout l'établissement.
  final bool wholeEstablishment;

  /// Unités de rattachement (et unités choisies des rôles).
  final Set<String> unitIds;
  final bool isOwner;

  bool can(String permission) => permissions.contains(permission);

  /// Peut agir dans [unitId] (son unité, ou tout l'établissement).
  bool covers(String? unitId) =>
      wholeEstablishment || (unitId != null && unitIds.contains(unitId));
}

/// Compte courant, partagé par les use cases et les sources de données.
class CurrentAccountHolder {
  CurrentAccount? _value;

  CurrentAccount? get valueOrNull => _value;

  CurrentAccount get value =>
      _value ?? (throw StateError("Personne n'est connecté."));

  set value(CurrentAccount? account) => _value = account;

  void clear() => _value = null;
}
