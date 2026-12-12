import 'package:flutter/widgets.dart';

import '../../enums/enums.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../data/tone_swatch.dart';
import '../surfaces/app_card.dart';
import 'toggles.dart';

/// Niveau de priorité à choisir : couleur, nom, délai d'alarme, bouton radio.
class PriorityOption extends StatelessWidget {
  const PriorityOption({
    super.key,
    required this.label,
    required this.detail,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String detail;
  final PriorityTone tone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppCard(
      style: AppCardStyle.outlined,
      emphasis: selected ? AppCardEmphasis.selected : AppCardEmphasis.none,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      onTap: onTap,
      semanticLabel: '$label, $detail',
      child: Row(
        children: [
          ToneSwatch(tone: tone, size: AppDimens.colorSwatchSmall),
          const SizedBox(width: AppDimens.space14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.item),
                Text(detail, style: t.subtitle),
              ],
            ),
          ),
          const SizedBox(width: AppDimens.space14),
          AppRadio(selected: selected),
        ],
      ),
    );
  }
}
