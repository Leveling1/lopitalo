import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_fonts.dart';
import 'package:lopitalo/core/themes/app_theme.dart';

/// Graisses déclarées dans pubspec.yaml (une police variable par famille).
const _included = {
  AppFonts.family: AppFonts.weights,
  AppFonts.monoFamily: AppFonts.monoWeights,
};

/// Styles du thème Material et quelques styles de `context.text`, couvrant
/// chaque graisse de la rampe.
List<TextStyle?> _styles() {
  final t = AppTheme.light.textTheme;
  const x = AppTextStyles.standard;
  return [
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
    x.headlineMedium,
    x.appBarTitle,
    x.section,
    x.item,
    x.tag,
    x.subtitle,
    x.mono,
    x.monoStrong,
    x.monoRegular,
    x.subtitle.withWeight(AppFonts.bold),
  ];
}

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
    for (final style in _styles()) {
      final weight = style!.fontWeight!.value;
      expect(
        _included[style.fontFamily],
        contains(weight),
        reason: '${style.fontFamily} $weight',
      );
    }
  });

  test('l\'axe « wght » de la police variable suit la graisse', () {
    for (final style in _styles()) {
      final weight = style!.fontWeight!.value.toDouble();
      expect(style.fontVariations, [
        FontVariation.weight(weight),
      ], reason: '${style.fontFamily} $weight');
    }
  });
}
