import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Constante relevée : nom, valeur, interprétation écrite.
///
/// Une valeur hors norme est en rouge, avec le mot (« élevée », « basse »).
class VitalRow extends StatelessWidget {
  const VitalRow({
    super.key,
    required this.label,
    required this.value,
    required this.flag,
    this.alert = false,
  });

  final String label;
  final String value;
  final String flag;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Semantics(
      label: '$label : $value, $flag',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space16,
          vertical: AppDimens.space12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(label, style: t.bodyInk)),
            const SizedBox(width: AppDimens.space10),
            Text(
              value,
              style: alert ? t.monoStrong.copyWith(color: p.urgent) : t.mono,
            ),
            const SizedBox(width: AppDimens.space10),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppDimens.vitalFlagWidth,
              ),
              child: Text(
                flag,
                textAlign: TextAlign.right,
                style: alert
                    ? t.captionBold.copyWith(color: p.urgent)
                    : t.caption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
