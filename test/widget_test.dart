import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/app/lopitalo.dart';
import 'package:lopitalo/core/di/service_locator.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:lopitalo/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:lopitalo/app/splash/presentation/screens/splash_screen.dart';

void main() {
  setUp(() async {
    await sl.reset();
    await initDi();
    // Pas de trousseau du téléphone en test : appareil neuf, en mémoire.
    sl
      ..allowReassignment = true
      ..registerLazySingleton<SecretStore>(MemorySecretStore.new);
  });

  testWidgets("l'app démarre sur le splash puis affiche l'onboarding", (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    // go_router construit la première route à l'image suivante.
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);

    // Passe l'écran de démarrage. Les illustrations de l'onboarding tournent
    // en boucle : on avance le temps au lieu d'attendre la fin des animations.
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
