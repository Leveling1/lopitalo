import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';

/// Carte d'un lit : numéro, priorité écrite, patient, motif, jour.
///
/// Un lit libre est blanc avec « Admettre » ; un lit indisponible donne sa
/// raison.
class BedCard extends StatelessWidget {
  const BedCard({
    super.key,
    required this.bed,
    required this.onTap,
    this.selected = false,
    this.compact = false,
    this.subtitle,
  });

  final WardBed bed;
  final VoidCallback onTap;
  final bool selected;

  /// Lit libre réduit (changement de lit) : numéro et salle.
  final bool compact;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final occupied = bed.state == BedState.occupied;
    final content = switch (bed.state) {
      BedState.occupied => _Occupied(bed: bed),
      BedState.free => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BedNumber(bed.bed),
          const SizedBox(height: AppDimens.space4),
          Text(subtitle ?? 'Libre', style: t.subtitle),
          if (!compact) ...[
            const Spacer(),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(AppIcons.add, size: AppDimens.iconMd, color: p.link),
                const SizedBox(width: AppDimens.space4),
                Text('Admettre', style: t.linkSmall),
              ],
            ),
          ],
        ],
      ),
      BedState.unavailable => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BedNumber(bed.bed),
          const SizedBox(height: AppDimens.space4),
          Text('Indisponible', style: t.subtitle),
          const Spacer(),
          Text(bed.note ?? '', style: t.caption),
        ],
      ),
    };
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: compact
            ? AppDimens.bedCardFreeMinHeight
            : AppDimens.bedCardMinHeight,
      ),
      child: AppCard(
        style: occupied ? AppCardStyle.filled : AppCardStyle.outlined,
        emphasis: selected ? AppCardEmphasis.selected : AppCardEmphasis.none,
        padding: const EdgeInsets.all(AppDimens.space12),
        onTap: onTap,
        semanticLabel: occupied
            ? 'Lit ${bed.bed}, ${bed.patient}, ${bed.priority}'
            : 'Lit ${bed.bed}, ${bed.state == BedState.free ? 'libre' : 'indisponible'}',
        child: content,
      ),
    );
  }
}

class _Occupied extends StatelessWidget {
  const _Occupied({required this.bed});

  final WardBed bed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: BedNumber(bed.bed)),
            const SizedBox(width: AppDimens.space6),
            PriorityTag(
              label: bed.priority ?? '',
              tone: bed.tone,
              size: PriorityTagSize.tiny,
            ),
          ],
        ),
        const SizedBox(height: AppDimens.space8),
        Text(bed.patient ?? '', style: t.itemSmall),
        const SizedBox(height: AppDimens.space4),
        Text(
          bed.diagnosis ?? '',
          style: t.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const Spacer(),
        Row(
          children: [
            if (bed.late != null) ...[
              AppIcon(AppIcons.clock, size: AppDimens.iconSm, color: p.urgent),
              const SizedBox(width: AppDimens.space4),
              Text(bed.late!, style: t.captionBold.copyWith(color: p.urgent)),
            ],
            const Spacer(),
            Text(bed.day ?? '', style: t.bedDay),
          ],
        ),
      ],
    );
  }
}
