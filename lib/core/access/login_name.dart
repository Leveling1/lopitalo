// Dart pur : identifiant de connexion du personnel.

import 'identifiers.dart';

/// Identifiant de connexion du personnel : `NOM POSTNOM PRÉNOM`.
///
/// Majuscules, accents, tirets et espaces en trop sont ignorés à la saisie.
/// Le postnom est facultatif : tous les établissements ne l'utilisent pas.
abstract final class LoginName {
  static String of({
    required String lastName,
    required String firstName,
    String? middleName,
  }) => full(
    lastName: lastName,
    middleName: middleName,
    firstName: firstName,
  ).toUpperCase();

  /// Nom complet, dans le même ordre, avec la casse enregistrée.
  static String full({
    required String lastName,
    required String firstName,
    String? middleName,
  }) => [
    for (final part in [lastName, middleName ?? '', firstName])
      if (part.trim().isNotEmpty) part.trim().replaceAll(RegExp(r'\s+'), ' '),
  ].join(' ');

  /// Le postnom oublié est accepté : un téléphone n'ouvre de toute façon que
  /// le compte qui lui est lié, et le mot de passe reste exigé.
  static bool matches(
    String input, {
    required String lastName,
    required String firstName,
    String? middleName,
  }) {
    final typed = _key(input);
    if (typed.isEmpty) return false;
    return typed ==
            _key(
              full(
                lastName: lastName,
                middleName: middleName,
                firstName: firstName,
              ),
            ) ||
        typed == _key(full(lastName: lastName, firstName: firstName));
  }

  static String _key(String value) {
    final ascii = Identifiers.ascii(value).replaceAll(' ', '');
    // Écriture non latine : comparaison directe.
    return ascii.isNotEmpty
        ? ascii
        : value.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  }
}
