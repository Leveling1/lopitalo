import 'package:flutter/material.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../forms/app_input.dart';
import '../icons/app_icon.dart';
import 'app_top_bar.dart';

/// Barre du haut d'un écran de recherche : une `AppBar` avec la flèche de
/// retour et le champ de recherche, clavier ouvert.
class AppSearchBar extends StatelessWidget implements PreferredSizeWidget {
  const AppSearchBar({super.key, required this.placeholder, this.onChanged});

  final String placeholder;
  final ValueChanged<String>? onChanged;

  @override
  Size get preferredSize => const Size.fromHeight(AppDimens.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final bg = context.palette.surface;
    return AppBar(
      backgroundColor: bg,
      systemOverlayStyle: AppSystemBars.of(top: bg, bottom: bg),
      automaticallyImplyLeading: false,
      leadingWidth: AppDimens.space4 + AppDimens.minTouchTarget,
      leading: const Padding(
        padding: EdgeInsets.only(left: AppDimens.space4),
        child: TopBarBackButton(),
      ),
      titleSpacing: AppDimens.space4,
      title: Padding(
        padding: const EdgeInsets.only(right: AppDimens.space12),
        child: AppInput(
          placeholder: placeholder,
          leadingIcon: AppIcons.search,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: onChanged,
          semanticLabel: placeholder,
        ),
      ),
    );
  }
}
