import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/brand/app_wordmark.dart';

/// Barre du haut de la connexion sur téléphone : une `AppBar` bleu ciel
/// avec le nom « Lopitalo » en blanc. Le bleu passe sous l'heure et la
/// batterie.
class LoginBrandBar extends StatelessWidget implements PreferredSizeWidget {
  const LoginBrandBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(AppDimens.loginBarHeight);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppBar(
      backgroundColor: p.brand,
      systemOverlayStyle: AppSystemBars.of(top: p.brand, bottom: p.background),
      automaticallyImplyLeading: false,
      toolbarHeight: AppDimens.loginBarHeight,
      titleSpacing: AppDimens.space16,
      // Nom à 32 du haut et 28 du bas, comme sur la maquette.
      title: const Padding(
        padding: EdgeInsets.only(top: AppDimens.space4),
        child: AppWordmark(size: AppDimens.wordmarkLogin, onDark: true),
      ),
    );
  }
}
