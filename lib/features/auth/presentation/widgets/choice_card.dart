import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/icon_box.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';

/// Grande carte du choix de départ (établissement ou membre du personnel).
///
/// Sur tablette ([large]) : icône plus grande, titre au-dessus d'un lien.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.large = false,
    this.linkLabel,
  });

  final AppIcons icon;
  final String title;
  final VoidCallback onTap;
  final bool large;
  final String? linkLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    final box = IconBox(
      icon,
      tone: IconBoxTone.brand,
      size: large ? AppDimens.iconBoxHero : AppDimens.iconBoxLarge,
      iconSize: AppDimens.iconXl,
    );
    return AppCard(
      style: AppCardStyle.outlined,
      radius: AppDimens.radiusLg,
      padding: EdgeInsets.all(large ? AppDimens.space28 : AppDimens.space20),
      onTap: onTap,
      semanticLabel: title,
      child: large
          ? ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight:
                    AppDimens.choiceCardMinHeight - AppDimens.space28 * 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  box,
                  const SizedBox(height: AppDimens.space16),
                  Text(title, style: t.headlineSmall),
                  const SizedBox(height: AppDimens.space16),
                  if (linkLabel != null)
                    Row(
                      children: [
                        Text(linkLabel!, style: t.link),
                        const SizedBox(width: AppDimens.space8),
                        AppIcon(
                          AppIcons.arrowRight,
                          size: AppDimens.iconLg,
                          color: p.link,
                        ),
                      ],
                    ),
                ],
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                box,
                const SizedBox(width: AppDimens.space16),
                Expanded(child: Text(title, style: t.titleLarge)),
              ],
            ),
    );
  }
}
