import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Onglets d'un écran : texte gras, trait bleu marine sous l'onglet actif.
///
/// Avec [expand], les onglets se partagent toute la largeur à parts égales
/// (pour peu d'onglets). Sinon ils gardent leur largeur et défilent.
class AppTabs extends StatelessWidget {
  const AppTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.horizontalPadding = AppDimens.space8,
    this.expand = false,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final double horizontalPadding;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.line, width: AppDimens.borderThin),
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: expand
          ? Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    child: _Tab(tabs: this, index: i),
                  ),
              ],
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < labels.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppDimens.space4),
                    _Tab(tabs: this, index: i),
                  ],
                ],
              ),
            ),
    );
  }
}

/// Un onglet, avec son trait sous l'onglet actif.
class _Tab extends StatelessWidget {
  const _Tab({required this.tabs, required this.index});

  final AppTabs tabs;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Pressable(
      onTap: () => tabs.onChanged(index),
      selected: index == tabs.selected,
      semanticLabel: tabs.labels[index],
      builder: (context, _) => Container(
        height: AppDimens.tabHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.space10),
        alignment: Alignment.center,
        decoration: index == tabs.selected
            ? BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: p.ink,
                    width: AppDimens.tabIndicator,
                  ),
                ),
              )
            : null,
        child: Text(
          tabs.labels[index],
          style: index == tabs.selected ? t.tabActive : t.tab,
        ),
      ),
    );
  }
}
