// Dart pur : fabrication des identifiants lisibles.

abstract final class Identifiers {
  static const _accents = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'á': 'a',
    'ç': 'c',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'í': 'i',
    'ô': 'o',
    'ö': 'o',
    'ó': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ú': 'u',
    'ÿ': 'y',
    'ñ': 'n',
    'œ': 'oe',
    'æ': 'ae',
  };

  static const _smallWords = {
    'de',
    'du',
    'des',
    'la',
    'le',
    'les',
    'l',
    'd',
    'et',
    'en',
    'au',
    'aux',
  };

  /// Texte en minuscules, sans accents ni ponctuation.
  static String ascii(String value) {
    final lower = value.toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_accents[char] ?? char);
    }
    return buffer.toString().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
  }

  /// Code de l'établissement : initiales du nom (3 lettres au plus) et
  /// [suffix] (2 caractères tirés au hasard). Préfixe des identifiants.
  ///
  /// Hors ligne, on ne peut pas vérifier qu'il est unique sur toute la
  /// plateforme : le suffixe rend une collision très improbable, et le
  /// serveur la refusera à la première synchronisation.
  static String establishmentCode(String name, String suffix) {
    final words = ascii(name)
        .split(' ')
        .where((w) => w.isNotEmpty && !_smallWords.contains(w))
        .toList();
    var letters = words.map((w) => w[0]).join();
    if (letters.length < 2 && words.isNotEmpty) {
      letters = words.first.padRight(3, 'x').substring(0, 3);
    }
    if (letters.isEmpty) letters = 'etb';
    final head = letters.length > 3 ? letters.substring(0, 3) : letters;
    return '${head.toUpperCase()}$suffix';
  }

  /// Identifiant de connexion : `CODE-` + initiale du prénom + nom
  /// (`HBE7K-mkalala`). [index] départage les homonymes.
  static String username(
    String establishmentCode,
    String firstName,
    String lastName, {
    int index = 1,
  }) {
    final first = ascii(firstName).replaceAll(' ', '');
    final last = ascii(lastName).replaceAll(' ', '');
    var base = '${first.isEmpty ? '' : first[0]}$last';
    if (base.isEmpty) base = 'compte';
    if (base.length > 20) base = base.substring(0, 20);
    return '$establishmentCode-$base${index > 1 ? index : ''}';
  }
}
