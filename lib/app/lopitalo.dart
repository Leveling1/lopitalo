import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_colors.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/lopitalo_logo.dart';
import 'package:lopitalo/features/splash/presentation/screens/splash_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lopitalo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: SplashScreen(next: (_) => const _HomePlaceholder()),
    );
  }
}

/// Écran d'accueil provisoire, en attendant le routeur et l'écran de connexion.
class _HomePlaceholder extends StatelessWidget {
  const _HomePlaceholder();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LopitaloLogo(size: 112),
            const SizedBox(height: 24),
            LopitaloName(style: text.displaySmall),
            const SizedBox(height: 8),
            Text(
              'Suivi des patients hospitalisés',
              style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
