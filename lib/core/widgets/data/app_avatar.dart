import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Taille d'un avatar.
enum AppAvatarSize { small, regular, large }

/// Avatar carré aux coins squircle : initiales ou icône.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.initials,
    this.icon,
    this.size = AppAvatarSize.regular,
    this.background,
    this.foreground,
    this.iconSize,
  }) : assert(initials != null || icon != null);

  final String? initials;
  final AppIcons? icon;
  final AppAvatarSize size;

  /// Fond (par défaut : bleu très clair).
  final Color? background;
  final Color? foreground;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (side, radius, style) = switch (size) {
      AppAvatarSize.small => (
        AppDimens.avatarSm,
        AppDimens.radiusSm,
        context.text.avatarSmall,
      ),
      AppAvatarSize.regular => (
        AppDimens.avatar,
        AppDimens.radiusMd,
        context.text.avatar,
      ),
      AppAvatarSize.large => (
        AppDimens.avatarLg,
        AppDimens.radiusLg,
        context.text.avatarLarge,
      ),
    };
    final fg = foreground ?? p.ink;
    return Container(
      width: side,
      height: side,
      decoration: AppShapes.box(
        color: background ?? p.surfaceTint,
        radius: radius,
      ),
      alignment: Alignment.center,
      child: icon != null
          ? AppIcon(icon!, color: fg, size: iconSize ?? AppDimens.icon)
          : Text(initials!, style: style.copyWith(color: fg)),
    );
  }
}
