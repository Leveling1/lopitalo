import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Côté où un panneau est séparé de son voisin par un trait fin.
enum PaneDivider { none, left, right }

/// Panneau d'une mise en page à plusieurs colonnes (tablette, ordinateur).
///
/// Largeur fixe ([width]) ou partagée ([flex]) ; séparé de son voisin par un
/// trait fin du côté [divider].
class Pane extends StatelessWidget {
  const Pane({
    super.key,
    required this.child,
    this.width,
    this.flex = 1,
    this.divider = PaneDivider.none,
    this.color,
  });

  final Widget child;
  final double? width;
  final int flex;
  final PaneDivider divider;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(
      color: context.palette.line,
      width: AppDimens.borderThin,
    );
    final box = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          left: divider == PaneDivider.left ? side : BorderSide.none,
          right: divider == PaneDivider.right ? side : BorderSide.none,
        ),
      ),
      child: ColoredBox(color: color ?? context.palette.surface, child: child),
    );
    if (width != null) return SizedBox(width: width, child: box);
    return Expanded(flex: flex, child: box);
  }
}

/// Colonnes côte à côte, pleine hauteur.
class SplitPanes extends StatelessWidget {
  const SplitPanes({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
}
