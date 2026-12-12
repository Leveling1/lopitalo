import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// En-tête de section : titre à gauche, précision ou lien à droite.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.meta,
    this.action,
    this.actionIcon,
    this.onAction,
    this.titleColor,
    this.padding = const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space20,
      AppDimens.space16,
      AppDimens.space10,
    ),
  });

  final String title;

  /// Précision en gris (nombre, date…).
  final String? meta;

  /// Lien d'action en bleu (« Tout voir », « Demander »…).
  final String? action;
  final AppIcons? actionIcon;
  final VoidCallback? onAction;
  final Color? titleColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(title, style: t.section.copyWith(color: titleColor)),
          ),
          if (meta != null) ...[
            const SizedBox(width: AppDimens.space12),
            Text(meta!, style: t.sectionMeta),
          ],
          if (action != null) ...[
            const SizedBox(width: AppDimens.space12),
            Pressable(
              onTap: onAction ?? () {},
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (actionIcon != null) ...[
                    AppIcon(
                      actionIcon!,
                      size: AppDimens.iconMd,
                      color: context.palette.link,
                    ),
                    const SizedBox(width: AppDimens.space4),
                  ],
                  Text(action!, style: t.sectionLink),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
