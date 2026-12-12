import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import 'app_avatar.dart';

/// Geste proposé dans une feuille : icône sur fond bleu très clair et
/// libellé.
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    builder: (context, pressed) => Container(
      constraints: const BoxConstraints(minHeight: AppDimens.actionRowHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space4),
      // Fond d'appui arrondi (squircle).
      decoration: AppShapes.box(
        color: pressed
            ? context.palette.surfaceTint
            : context.palette.transparent,
      ),
      child: Row(
        children: [
          AppAvatar(icon: icon),
          const SizedBox(width: AppDimens.space14),
          Expanded(child: Text(label, style: context.text.item)),
        ],
      ),
    ),
  );
}
