import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_fonts.dart';
import 'package:lopitalo/core/themes/app_theme.dart';

/// Graisses réellement incluses dans assets/fonts/ (voir pubspec.yaml).
const _included = {
  AppFonts.family: {400, 700, 800},
  AppFonts.monoFamily: {400, 700},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'les polices sont déclarées et leurs fichiers sont dans l\'app',
    () async {
      final manifest =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      final declared = <String, Set<int>>{};
      for (final entry in manifest.cast<Map<String, dynamic>>()) {
        for (final font
            in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
          final data = await rootBundle.load(font['asset'] as String);
          expect(
            data.lengthInBytes,
            greaterThan(10000),
            reason: font['asset'] as String,
          );
          declared
              .putIfAbsent(entry['family'] as String, () => {})
              .add(font['weight'] as int? ?? 400);
        }
      }
      for (final family in _included.keys) {
        expect(declared[family], _included[family], reason: family);
      }
    },
  );

  test('le thème n\'utilise que des polices et graisses incluses', () {
    final t = AppTheme.light.textTheme;
    final styles = <TextStyle?>[
      t.displaySmall,
      t.headlineMedium,
      t.headlineSmall,
      t.titleLarge,
      t.titleMedium,
      t.titleSmall,
      t.bodyLarge,
      t.bodyMedium,
      t.bodySmall,
      t.labelLarge,
      t.labelMedium,
      t.labelSmall,
      AppFonts.vitals(),
      AppFonts.vitals(weight: AppFonts.regular),
    ];
    for (final style in styles) {
      final weight = style!.fontWeight!.value;
      expect(
        _included[style.fontFamily],
        contains(weight),
        reason: '${style.fontFamily} $weight',
      );
    }
  });
}
