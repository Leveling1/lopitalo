import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/app/lopitalo.dart';
import 'package:lopitalo/core/widgets/lopitalo_logo.dart';

void main() {
  testWidgets('le logo s\'affiche dans toutes ses variantes', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            LopitaloLogo(size: 64),
            LopitaloLogo(size: 64, variant: LopitaloLogoVariant.onDark),
            LopitaloLogo(size: 64, variant: LopitaloLogoVariant.onSky),
            LopitaloWordmark(),
          ],
        ),
      ),
    );
    expect(find.byType(LopitaloLogo), findsNWidgets(4));
    expect(find.bySemanticsLabel('Lopitalo'), findsNWidgets(4));
    expect(tester.getSize(find.byType(LopitaloLogo).first), const Size(64, 64));
    expect(find.byType(LopitaloName), findsOneWidget);
  });

  testWidgets('l\'écran d\'accueil montre le logo et le nom', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(); // passe l'écran de démarrage (le pas est limité à 50 ms)
    expect(find.byType(LopitaloLogo), findsOneWidget);
    expect(find.byType(LopitaloName), findsOneWidget);
    expect(find.text('Suivi des patients hospitalisés'), findsOneWidget);
  });
}
