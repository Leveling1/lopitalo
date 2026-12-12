import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import 'app_icons.dart';

export 'app_icons.dart';

/// Une icône de Lopitalo (SVG), pleine par défaut.
///
/// La couleur suit le texte autour (`DefaultTextStyle`, puis `IconTheme`),
/// sauf si [color] est donné. [outline] affiche la version en contour, réservée
/// aux onglets inactifs de la navigation.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = AppDimens.icon,
    this.color,
    this.outline = false,
    this.semanticLabel,
  });

  final AppIcons icon;
  final double size;
  final Color? color;
  final bool outline;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final resolved =
        color ??
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color ??
        context.palette.ink;
    return SvgPicture.asset(
      outline ? icon.outlineAsset : icon.solidAsset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(resolved, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
