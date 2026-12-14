import 'package:flutter/material.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_icon_button.dart';
import '../icons/app_icon.dart';

/// Pont de présentation : le composant ne connaît ni use case ni repository.
class AppRefreshScope extends InheritedWidget {
  const AppRefreshScope({
    super.key,
    required this.refresh,
    required this.busy,
    required this.message,
    required super.child,
  });
  final Future<void> Function() refresh;
  final bool busy;
  final String message;
  static AppRefreshScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppRefreshScope>();
  @override
  bool updateShouldNotify(AppRefreshScope oldWidget) =>
      busy != oldWidget.busy || message != oldWidget.message;
}

/// Appui accessible sur les trois formats et geste de tirage sur les listes.
class AppDataRefresh extends StatelessWidget {
  const AppDataRefresh({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final scope = AppRefreshScope.maybeOf(context);
    if (scope == null) return child;
    final scrollBehavior = ScrollConfiguration.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    scope.message,
                    style: context.text.caption,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              AppIconButton(
                icon: AppIcons.sync,
                label: scope.busy
                    ? 'Actualisation en cours'
                    : 'Actualiser les données',
                onPressed: scope.busy
                    ? null
                    : () {
                        scope.refresh();
                      },
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: scope.refresh,
            color: context.palette.action,
            // Seul un tirage en haut d'une liste principale actualise la page.
            notificationPredicate: (n) =>
                n.depth == 0 && n.metrics.axisDirection == AxisDirection.down,
            child: ScrollConfiguration(
              behavior: scrollBehavior.copyWith(
                // Les listes courtes restent tirables sans perdre les limites
                // Android ni le rebond iOS fournis par la configuration courante.
                physics: AlwaysScrollableScrollPhysics(
                  parent: scrollBehavior.getScrollPhysics(context),
                ),
              ),
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}
