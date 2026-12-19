import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:lopitalo/features/settings/presentation/widgets/settings_text_scale.dart';
import 'package:lopitalo/app/auto_lock.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/notification_tap_listener.dart';
import 'package:lopitalo/core/bloc/bloc_scope.dart';
import 'package:lopitalo/core/routes/app_router.dart';
import 'package:lopitalo/core/themes/app_theme.dart';

/// Créé une seule fois, hors de `build`, pour que la navigation ne soit pas
/// réinitialisée à chaque reconstruction de [MyApp].
final _appRouter = AppRouter().router;

/// Racine de l'application : blocs globaux, thème et navigation (go_router).
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocScope(
      child: MaterialApp.router(
        title: 'Lopitalo',
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _appRouter,
        // Sous toutes les pages (chacune a son Scaffold) : jamais le fond
        // noir de la fenêtre d'Android pendant un changement de page.
        builder: (context, child) => AutoLock(
          router: _appRouter,
          child: NotificationTapListener(
            router: _appRouter,
            child: SettingsTextScale(
              child: ColoredBox(
                color: context.palette.background,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
