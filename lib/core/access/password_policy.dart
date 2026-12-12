// Dart pur : règles du mot de passe (docs/securite.md §4.2).

/// Une règle et si elle est respectée.
class PasswordCheck {
  const PasswordCheck(this.label, {required this.met});

  final String label;
  final bool met;
}

abstract final class PasswordPolicy {
  static const minLength = 8;

  /// Règles affichées sous le champ, dans cet ordre.
  static List<PasswordCheck> check(String password, {String? identifier}) => [
    PasswordCheck(
      'Au moins $minLength caractères',
      met: password.length >= minLength,
    ),
    PasswordCheck(
      'Au moins un chiffre',
      met: password.contains(RegExp(r'\d')),
    ),
    PasswordCheck(
      "Différent de l'identifiant",
      met:
          password.isNotEmpty &&
          (identifier == null ||
              password.toLowerCase() != identifier.toLowerCase()),
    ),
  ];

  static bool isValid(String password, {String? identifier}) =>
      check(password, identifier: identifier).every((c) => c.met);
}
