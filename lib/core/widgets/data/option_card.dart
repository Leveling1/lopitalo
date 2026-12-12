import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import '../surfaces/app_card.dart';
import 'icon_box.dart';

/// Carte d'option : carré d'icône, titre, précision, chevron.
///
/// [recommended] entoure la carte d'un contour bleu marine.
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.recommended = false,
    this.onTap,
  });

  final AppIcons icon;
  final String title;
  final String? subtitle;
  final bool recommended;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppCard(
      style: AppCardStyle.outlined,
      emphasis: recommended ? AppCardEmphasis.strong : AppCardEmphasis.none,
      onTap: onTap ?? () {},
      semanticLabel: title,
      child: Row(
        children: [
          IconBox(icon),
          const SizedBox(width: AppDimens.space14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.item),
                if (subtitle != null) Text(subtitle!, style: t.subtitle),
              ],
            ),
          ),
          const SizedBox(width: AppDimens.space14),
          AppIcon(AppIcons.chevronRight, color: context.palette.inkSecondary),
        ],
      ),
    );
  }
}
