// Fichier temporaire de vérification visuelle (à supprimer).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_fonts.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/charts/horizontal_bars.dart';
import 'package:lopitalo/core/widgets/data/app_progress_bar.dart';

Future<void> _load(String family, String asset) async {
  final loader = FontLoader(family)..addFont(rootBundle.load(asset));
  await loader.load();
}

void main() {
  testWidgets('bars', (tester) async {
    await _load(
      AppFonts.family,
      'assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf',
    );
    await _load(
      AppFonts.monoFamily,
      'assets/fonts/AtkinsonHyperlegibleMono-Variable.ttf',
    );
    tester.view.physicalSize = const Size(1200, 520);
    tester.view.devicePixelRatio = 2;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const HorizontalBars(
                  entries: [
                    BarEntry(
                      label: 'Chirurgie',
                      ratio: 0.75,
                      value: '18/24',
                      rest: '6',
                    ),
                    BarEntry(
                      label: 'Médecine int.',
                      ratio: 0.9,
                      value: '27/30',
                      rest: '3',
                    ),
                    BarEntry(
                      label: 'Pédiatrie',
                      ratio: 0.55,
                      value: '11/20',
                      rest: '9',
                    ),
                    BarEntry(
                      label: 'Gynéco',
                      ratio: 0.03,
                      value: '1/30',
                      rest: '29',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const AppProgressBar(value: 0.6),
                const SizedBox(height: 24),
                Builder(
                  builder: (context) {
                    final t = context.text;
                    return Wrap(
                      spacing: 16,
                      children: [
                        Text('Section 700', style: t.section),
                        Text('Item 600', style: t.item),
                        Text('Tag 500', style: t.tag),
                        Text('Texte 400', style: t.bodyInk),
                        Text('38,6 °C', style: t.mono),
                        Text('38,6 °C', style: t.monoStrong),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('zz_scratch_bars.png'),
    );
  });
}
