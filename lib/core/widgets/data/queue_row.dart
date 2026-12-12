import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../surfaces/app_card.dart';

/// Demande dans la file du laboratoire : examen, patient, attente, étape.
///
/// L'attente est en rouge pour un examen urgent.
class QueueRow extends StatelessWidget {
  const QueueRow({
    super.key,
    required this.exam,
    required this.where,
    required this.wait,
    required this.step,
    this.urgent = false,
    this.onTap,
  });

  final String exam;
  final String where;
  final String wait;
  final String step;
  final bool urgent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppCard(
      style: AppCardStyle.outlined,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      onTap: onTap ?? () {},
      semanticLabel: '$exam, $where, attente $wait, $step',
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(exam, style: t.item),
                Text(
                  where,
                  style: t.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDimens.space12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                wait,
                style: urgent
                    ? t.queueWait.copyWith(color: context.palette.urgent)
                    : t.queueWait,
              ),
              Text(step, style: t.caption),
            ],
          ),
        ],
      ),
    );
  }
}
