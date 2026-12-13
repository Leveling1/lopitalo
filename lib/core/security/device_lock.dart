import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Résultat d'une demande de déverrouillage.
enum DeviceLockResult {
  /// La personne a déverrouillé avec le verrou du téléphone.
  success,

  /// Elle a annulé, ou le code était faux.
  failed,

  /// Le téléphone n'a pas de verrou d'écran : l'application refuse d'ouvrir
  /// les données (docs/securite.md §4.4).
  noScreenLock,

  /// Pas de verrou de téléphone ici (navigateur, ordinateur) : il faut le
  /// mot de passe.
  unavailable,
}

/// Le verrou de l'application est celui du téléphone : code, schéma,
/// empreinte ou visage. L'application n'a pas de PIN à elle.
abstract class DeviceLock {
  Future<DeviceLockResult> unlock(String reason);
}

/// Implémentation avec `local_auth`.
class SystemDeviceLock implements DeviceLock {
  SystemDeviceLock([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<DeviceLockResult> unlock(String reason) async {
    if (kIsWeb) return DeviceLockResult.unavailable;
    try {
      if (!await _auth.isDeviceSupported()) {
        return DeviceLockResult.noScreenLock;
      }
      final ok = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
      return ok ? DeviceLockResult.success : DeviceLockResult.failed;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet =>
          DeviceLockResult.noScreenLock,
        LocalAuthExceptionCode.uiUnavailable ||
        LocalAuthExceptionCode.deviceError => DeviceLockResult.unavailable,
        _ => DeviceLockResult.failed,
      };
    } on UnimplementedError {
      return DeviceLockResult.unavailable;
    } on MissingPluginException {
      return DeviceLockResult.unavailable;
    }
  }
}
