/// Qui écrit, depuis quel appareil, pour quel établissement.
///
/// Rempli à l'ouverture de la base (appareil et établissement), puis à la
/// connexion (compte). Toutes les écritures le lisent.
class DeviceContext {
  const DeviceContext({
    required this.establishmentId,
    required this.deviceId,
    required this.deviceCode,
    this.accountId,
  });

  final String establishmentId;
  final String deviceId;

  /// Code court de l'appareil, utilisé dans les n° provisoires (`A3`).
  final String deviceCode;

  /// Compte connecté, `null` avant la connexion.
  final String? accountId;

  DeviceContext withAccount(String? accountId) => DeviceContext(
    establishmentId: establishmentId,
    deviceId: deviceId,
    deviceCode: deviceCode,
    accountId: accountId,
  );
}

/// Contexte courant, partagé par les sources de données.
class DeviceContextHolder {
  DeviceContext? _value;

  bool get hasValue => _value != null;

  DeviceContext get value =>
      _value ??
      (throw StateError("Cet appareil n'est rattaché à aucun établissement."));

  set value(DeviceContext? context) => _value = context;

  void clear() => _value = null;
}
