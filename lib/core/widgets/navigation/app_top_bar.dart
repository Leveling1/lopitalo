import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_icon_button.dart';
import '../icons/app_icon.dart';

/// Bouton à gauche de la barre du haut.
enum TopBarLeading {
  none,

  /// Flèche de retour (écran secondaire).
  back,

  /// Croix (écran de saisie, parcours en étapes).
  close,
}

/// Barre du haut du téléphone et de la tablette : une `AppBar`, blanche
/// comme le fond, à placer dans `Scaffold.appBar` (via `AppPage`).
///
/// Titre en bleu marine, sous-titre gris (avec une petite icône si besoin),
/// boutons à droite. L'`AppBar` règle aussi les barres du système : sa
/// couleur passe sous l'heure et la batterie.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleIcon,
    this.leading = TopBarLeading.none,
    this.onLeading,
    this.actions = const [],
    this.divider = false,
    this.background,
    this.foreground,
  });

  final String title;
  final String? subtitle;
  final AppIcons? subtitleIcon;
  final TopBarLeading leading;

  /// Action du bouton de gauche (par défaut : revenir en arrière).
  final VoidCallback? onLeading;
  final List<Widget> actions;

  /// Trait fin sous la barre.
  final bool divider;

  /// Fond imposé (rare : rappel urgent).
  final Color? background;

  /// Couleur du titre et des icônes sur un fond imposé.
  final Color? foreground;

  @override
  Size get preferredSize => const Size.fromHeight(AppDimens.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final hasLeading = leading != TopBarLeading.none;
    final bg = background ?? p.surface;
    return AppBar(
      backgroundColor: bg,
      systemOverlayStyle: AppSystemBars.of(top: bg, bottom: p.background),
      automaticallyImplyLeading: false,
      leadingWidth: hasLeading
          ? AppDimens.space4 + AppDimens.minTouchTarget
          : null,
      leading: hasLeading
          ? Padding(
              padding: const EdgeInsets.only(left: AppDimens.space4),
              child: AppIconButton(
                icon: leading == TopBarLeading.close
                    ? AppIcons.close
                    : AppIcons.arrowLeft,
                label: leading == TopBarLeading.close ? 'Fermer' : 'Retour',
                color: foreground,
                onPressed: onLeading ?? () => _back(context),
              ),
            )
          : null,
      titleSpacing: hasLeading ? AppDimens.space4 : AppDimens.space16,
      shape: divider
          ? Border(
              bottom: BorderSide(color: p.line, width: AppDimens.borderThin),
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: foreground == null
                ? t.appBarTitle
                : t.appBarTitle.copyWith(color: foreground),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null)
            Row(
              children: [
                if (subtitleIcon != null) ...[
                  AppIcon(
                    subtitleIcon!,
                    size: AppDimens.iconSm,
                    color: foreground ?? p.inkSecondary,
                  ),
                  const SizedBox(width: AppDimens.space6),
                ],
                Flexible(
                  child: Text(
                    subtitle!,
                    style: foreground == null
                        ? t.appBarSubtitle
                        : t.appBarSubtitle.copyWith(color: foreground),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
        ],
      ),
      actionsPadding: const EdgeInsets.only(right: AppDimens.space4),
      actions: actions,
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }
}

/// `AppBar` sans barre de titre : seulement la couleur sous l'heure et la
/// batterie, et le style des barres du système.
///
/// Pour les pages sans barre de titre (onboarding, choix d'accès, rappel
/// urgent en rouge, scanner).
class AppStatusBar extends StatelessWidget implements PreferredSizeWidget {
  const AppStatusBar({super.key, this.background});

  /// Couleur du haut de la page (par défaut : le fond de l'application).
  final Color? background;

  @override
  Size get preferredSize => const Size.fromHeight(AppDimens.space0);

  @override
  Widget build(BuildContext context) {
    final bg = background ?? context.palette.background;
    return AppBar(
      backgroundColor: bg,
      systemOverlayStyle: AppSystemBars.of(top: bg, bottom: bg),
      automaticallyImplyLeading: false,
      toolbarHeight: AppDimens.space0,
    );
  }
}

/// Flèche de retour d'une barre du haut.
class TopBarBackButton extends StatelessWidget {
  const TopBarBackButton({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => AppIconButton(
    icon: AppIcons.arrowLeft,
    label: 'Retour',
    color: color,
    onPressed: () => AppTopBar._back(context),
  );
}
