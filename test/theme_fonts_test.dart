import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lopitalo/core/themes/app_fonts.dart';
import 'package:lopitalo/core/themes/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('les polices du thème se chargent depuis les assets, sans réseau', () async {
    final theme = AppTheme.light;
    final t = theme.textTheme;
    final styles = <TextStyle?>[
      t.displaySmall, t.headlineMedium, t.titleLarge, t.titleMedium,
      t.bodyLarge, t.bodyMedium, t.labelLarge, t.labelSmall,
      AppFonts.vitals(),
      AppFonts.vitals(weight: AppFonts.regular),
    ];
    // Échoue si une graisse utilisée n'est pas incluse dans assets/google_fonts/.
    await expectLater(GoogleFonts.pendingFonts(styles), completes);
  });
}
