import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// La compilation de publication retire les ressources Android qu'aucun code
/// natif n'utilise. Une icône de notification n'est nommée que depuis Dart :
/// sans `res/raw/keep.xml`, elle disparaît et toutes les notifications échouent
/// (invalid_icon), alors que tout marche en mode débogage.
void main() {
  test('chaque icône de notification est gardée en version de publication', () {
    final names = <String>{};
    final pattern = RegExp(r"AndroidInitializationSettings\(\s*'([^']+)'");
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is File && file.path.endsWith('.dart')) {
        names.addAll(
          pattern.allMatches(file.readAsStringSync()).map((m) => m[1]!),
        );
      }
    }
    expect(names, isNotEmpty);

    final keep = File(
      'android/app/src/main/res/raw/keep.xml',
    ).readAsStringSync();
    for (final name in names) {
      expect(
        File('android/app/src/main/res/drawable/$name.xml').existsSync() ||
            File('android/app/src/main/res/drawable/$name.png').existsSync(),
        isTrue,
        reason: 'Icône $name absente de res/drawable',
      );
      expect(
        keep,
        contains('@drawable/$name'),
        reason: 'Icône $name non listée dans res/raw/keep.xml',
      );
    }
  });
}
