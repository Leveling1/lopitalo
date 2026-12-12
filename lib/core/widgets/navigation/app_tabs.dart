import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Onglets d'un écran : texte gras, trait bleu marine sous l'onglet actif.
class AppTabs extends StatelessWidget {
  const AppTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.horizontalPadding = AppDimens.space8,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.line, width: AppDimens.borderThin),
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: AppDimens.space4),
              Pressable(
                onTap: () => onChanged(i),
                scale: 1,
                selected: i == selected,
                semanticLabel: labels[i],
                builder: (context, _) => Container(
                  height: AppDimens.tabHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.space10,
                  ),
                  alignment: Alignment.center,
                  decoration: i == selected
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
                    labels[i],
                    style: i == selected ? t.tabActive : t.tab,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
