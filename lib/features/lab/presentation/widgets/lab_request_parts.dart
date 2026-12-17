import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';

/// Examen à cocher dans le catalogue.
class ExamCheckRow extends StatelessWidget {
  const ExamCheckRow({
    super.key,
    required this.name,
    required this.selected,
    required this.onChanged,
  });

  final String name;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ListRow(
    minHeight: AppDimens.examRowHeight,
    gap: AppDimens.space14,
    padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
    leading: AppCheckbox(value: selected, onChanged: onChanged),
    title: name,
    onTap: () => onChanged(!selected),
  );
}

/// « Urgent » : fond rouge clair, interrupteur.
class UrgentToggle extends StatelessWidget {
  const UrgentToggle({
    super.key,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    // Lecteur d'écran : « Urgent » et l'interrupteur ne font qu'un.
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space16,
          vertical: AppDimens.space14,
        ),
        decoration: AppShapes.box(
          color: context.palette.urgentTint,
          radius: AppDimens.radiusMd,
        ),
        child: Row(
          children: [
            AppIcon(AppIcons.clock, color: context.palette.ink),
            const SizedBox(width: AppDimens.space14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Urgent', style: t.item),
                  Text(hint, style: t.subtitle),
                ],
              ),
            ),
            AppSwitch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

/// Nouveau résultat : contour bleu lien, valeurs hors norme en pastilles.
class NewResultCard extends StatelessWidget {
  const NewResultCard({
    super.key,
    required this.exam,
    required this.flags,
    required this.onTap,
  });

  final String exam;
  final List<(String, String)> flags;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return AppCard(
      emphasis: AppCardEmphasis.highlighted,
      onTap: onTap,
      semanticLabel: '$exam, résultat disponible',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(exam, style: t.item)),
              const AppTag(label: 'Résultat', icon: AppIcons.checkCircle),
            ],
          ),
          const SizedBox(height: AppDimens.space8),
          Wrap(
            spacing: AppDimens.space6,
            runSpacing: AppDimens.space6,
            children: [
              for (final (value, flag) in flags)
                AppTag(
                  label: value,
                  mono: true,
                  trailing: Text(flag, style: TextStyle(color: p.urgent)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Demande en cours : nom, « Urgent », trajet demandé → reçu → résultat.
class ExamTrackRow extends StatelessWidget {
  const ExamTrackRow({super.key, required this.track, this.onTap});

  final ExamTrack track;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return ListRow(
      crossAxisAlignment: CrossAxisAlignment.start,
      onTap: onTap,
      titleWidget: Wrap(
        spacing: AppDimens.space8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(track.name, style: t.item),
          if (track.urgent)
            const PriorityTag(
              label: 'Urgent',
              tone: PriorityTone.urgent,
              size: PriorityTagSize.small,
            ),
        ],
      ),
      subtitleWidget: Padding(
        padding: const EdgeInsets.only(top: AppDimens.space6),
        child: Wrap(
          spacing: AppDimens.space6,
          runSpacing: AppDimens.space4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < track.steps.length; i++) ...[
              if (i > 0)
                AppIcon(
                  AppIcons.chevronRight,
                  size: AppDimens.trackIcon,
                  color: p.inkSecondary,
                ),
              Text(
                track.steps[i].$1,
                style: track.steps[i].$2
                    ? t.captionBold.copyWith(color: p.ink)
                    : t.caption,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
