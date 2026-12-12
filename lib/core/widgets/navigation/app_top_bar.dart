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

/// Barre du haut du téléphone et de la tablette : blanche, comme le fond.
///
/// Titre en bleu marine, sous-titre gris (avec une petite icône si besoin),
/// boutons à droite.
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

  @override
  Size get preferredSize => const Size.fromHeight(AppDimens.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final hasLeading = leading != TopBarLeading.none;
    return Material(
      color: background ?? p.surface,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: AppDimens.appBarHeight,
          decoration: divider
              ? BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: p.line,
                      width: AppDimens.borderThin,
                    ),
                  ),
                )
              : null,
          padding: EdgeInsets.only(
            left: hasLeading ? AppDimens.space4 : AppDimens.space16,
            right: AppDimens.space4,
          ),
          child: Row(
            children: [
              if (hasLeading)
                AppIconButton(
                  icon: leading == TopBarLeading.close
                      ? AppIcons.close
                      : AppIcons.arrowLeft,
                  label: leading == TopBarLeading.close ? 'Fermer' : 'Retour',
                  onPressed: onLeading ?? () => _back(context),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppDimens.space4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: t.appBarTitle,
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
                                color: p.inkSecondary,
                              ),
                              const SizedBox(width: AppDimens.space6),
                            ],
                            Flexible(
                              child: Text(
                                subtitle!,
                                style: t.appBarSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppDimens.space2),
              ...actions,
            ],
          ),
        ),
      ),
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
