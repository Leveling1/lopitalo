import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Bandeau de l'établissement : icône, nom, précision, action à droite
/// (« Changer », chevron).
class EstablishmentBanner extends StatelessWidget {
  const EstablishmentBanner({
    super.key,
    required this.name,
    required this.detail,
    this.actionLabel,
    this.chevron = false,
    this.onTap,
  });

  final String name;

  /// Ville, ou « Établissement », ou « Changer d'établissement ».
  final String detail;

  /// Lien bleu à droite (« Changer »).
  final String? actionLabel;
  final bool chevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Pressable(
      onTap: onTap,
      semanticLabel: name,
      builder: (context, pressed) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space16,
          vertical: AppDimens.space14,
        ),
        decoration: AppShapes.box(color: p.surfaceTint),
        child: Row(
          children: [
            AppIcon(AppIcons.hospital, color: p.ink),
            const SizedBox(width: AppDimens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: t.item),
                  Text(detail, style: t.subtitle),
                ],
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(width: AppDimens.space12),
              Text(actionLabel!, style: t.link),
            ],
            if (chevron) ...[
              const SizedBox(width: AppDimens.space12),
              AppIcon(AppIcons.chevronRight, color: p.inkSecondary),
            ],
          ],
        ),
      ),
    );
  }
}
