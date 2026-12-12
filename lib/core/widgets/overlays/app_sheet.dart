import 'package:flutter/material.dart';

import '../../animations/app_motion.dart';
import '../../animations/sheet/sheet_transition.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../layout/app_layout.dart';

/// Ouvre une feuille flottante : elle ne touche pas les bords de l'écran
/// (marge de 8) et ses quatre coins sont en squircle.
///
/// Sur ordinateur, elle s'ouvre sur le côté droit, sur toute la hauteur.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final p = context.palette;
  final side = AppLayout.of(context).isDesktop;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fermer',
    barrierColor: p.scrim,
    transitionDuration: AppMotion.sheet,
    pageBuilder: (context, _, _) => side
        ? AppSideSheet(child: Builder(builder: builder))
        : Builder(builder: builder),
    transitionBuilder: (context, animation, _, child) =>
        SheetTransition(animation: animation, child: child),
  );
}

/// Contenu d'une feuille flottante du bas : poignée puis éléments espacés.
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.children,
    this.gap = AppDimens.space12,
  });

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (AppLayout.of(context).isDesktop) {
      return _SheetColumn(gap: gap, children: children);
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: AppDimens.sheetMargin,
            right: AppDimens.sheetMargin,
            bottom:
                AppDimens.sheetMargin + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AppDimens.formMaxWidth,
              maxHeight:
                  MediaQuery.sizeOf(context).height *
                  AppDimens.sheetMaxHeightRatio,
            ),
            child: Material(
              color: p.surface,
              shape: AppShapes.squircle(AppDimens.radiusXl),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space8,
                  AppDimens.space16,
                  AppDimens.space16,
                ),
                child: _SheetColumn(
                  gap: gap,
                  children: [const SheetGrab(), ...children],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetColumn extends StatelessWidget {
  const _SheetColumn({required this.gap, required this.children});

  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(height: gap),
        children[i],
      ],
    ],
  );
}

/// Poignée d'une feuille du bas.
class SheetGrab extends StatelessWidget {
  const SheetGrab({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: AppDimens.sheetGrabWidth,
      height: AppDimens.sheetGrabHeight,
      margin: const EdgeInsets.symmetric(vertical: AppDimens.space4),
      decoration: BoxDecoration(
        color: context.palette.dotInactive,
        borderRadius: BorderRadius.circular(AppDimens.sheetGrabHeight / 2),
      ),
    ),
  );
}

/// Feuille ouverte sur le côté droit (ordinateur).
class AppSideSheet extends StatelessWidget {
  const AppSideSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.space16),
        child: SizedBox(
          width: AppDimens.sideSheetWidth,
          height: double.infinity,
          child: Material(
            color: context.palette.surface,
            shape: AppShapes.squircle(AppDimens.radiusXl),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimens.space24),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Ouvre un dialogue centré, coins squircle.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required List<Widget> children,
}) {
  final p = context.palette;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fermer',
    barrierColor: p.scrim,
    transitionDuration: AppMotion.standard,
    pageBuilder: (context, _, _) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.space20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppDimens.readableMaxWidth,
          ),
          child: Material(
            color: p.surface,
            shape: AppShapes.squircle(AppDimens.radiusXl),
            child: Padding(
              padding: const EdgeInsets.all(AppDimens.space24),
              child: _SheetColumn(gap: AppDimens.space12, children: children),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
