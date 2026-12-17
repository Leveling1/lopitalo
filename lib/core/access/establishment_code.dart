import 'dart:convert';

import 'package:cryptography/dart.dart';

import '../security/secure_random.dart';

/// Code court de l'établissement, à saisir avant de se connecter.
///
/// Il est calculé à partir de l'identifiant interne de l'établissement : tous
/// les téléphones trouvent le même code, sans réseau ni donnée à synchroniser.
/// Ce n'est pas un secret : il dit seulement de quel établissement il s'agit.
/// Cinq caractères, pour ne pas le confondre avec un code d'invitation (six).
abstract final class EstablishmentCode {
  static const length = 5;

  static String of(String establishmentId) {
    const alphabet = SecureRandom.readableAlphabet;
    final bytes = const DartSha256()
        .hashSync(utf8.encode('lopitalo.establishment:$establishmentId'))
        .bytes;
    return [
      for (var i = 0; i < length; i++) alphabet[bytes[i] % alphabet.length],
    ].join();
  }

  /// Majuscules, sans espaces ni tirets.
  static String normalize(String code) =>
      code.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  static bool matches(String code, String establishmentId) =>
      normalize(code) == of(establishmentId);
}
