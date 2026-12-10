import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/app/lopitalo.dart';
import 'package:lopitalo/core/di/service_locator.dart';
import 'package:lopitalo/features/auth/presentation/screens/auth_screen.dart';
import 'package:lopitalo/features/splash/presentation/screens/splash_screen.dart';

void main() {
  setUp(() async {
    await sl.reset();
    await initDi();
  });

  testWidgets('l\'app démarre sur le splash puis affiche la connexion', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester
        .pumpAndSettle(); // passe l'écran de démarrage (le pas est limité à 50 ms)
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(AuthScreen), findsOneWidget);
  });
}
