// Exceptions de la base locale « Accès », traduites en `Failure` par le
// repository.

class NotEnrolledException implements Exception {
  const NotEnrolledException();
}

/// Le personnel se connecte sur un téléphone encore vierge : son compte n'y
/// est pas, il faut d'abord le code d'invitation.
class StaffNotEnrolledException implements Exception {
  const StaffNotEnrolledException();
}

/// Le code saisi désigne un autre établissement que celui de ce téléphone.
class WrongEstablishmentException implements Exception {
  const WrongEstablishmentException();
}

class WrongCredentialsException implements Exception {
  const WrongCredentialsException({this.remaining});

  /// Essais restants avant l'effacement des données de l'appareil.
  final int? remaining;
}

/// Le téléphone est lié à un autre compte : un téléphone, un compte
/// (docs/securite.md §6).
class DeviceOfOtherAccountException implements Exception {
  const DeviceOfOtherAccountException();
}

class AccountNotActivatedException implements Exception {
  const AccountNotActivatedException();
}

class AccountDisabledException implements Exception {
  const AccountDisabledException();
}

class DeviceWipedException implements Exception {
  const DeviceWipedException();
}

class DeviceRevokedException implements Exception {
  const DeviceRevokedException();
}

class PasswordRequiredException implements Exception {
  const PasswordRequiredException();
}

class NoScreenLockException implements Exception {
  const NoScreenLockException();
}

class UnlockCanceledException implements Exception {
  const UnlockCanceledException();
}

class InvalidInviteException implements Exception {
  const InvalidInviteException();
}

class TooManyAttemptsException implements Exception {
  const TooManyAttemptsException(this.wait);

  final Duration wait;
}

class InviteExpiredException implements Exception {
  const InviteExpiredException();
}

class AlreadyActivatedException implements Exception {
  const AlreadyActivatedException();
}

class OwnerAccessException implements Exception {
  const OwnerAccessException([
    this.message =
        'Aucun établissement actif n’est associé à ce compte administrateur.',
  ]);

  final String message;
}
