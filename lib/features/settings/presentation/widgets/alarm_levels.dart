import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/add_link.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/data/tone_swatch.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/core/animations/press/pressable.dart';

/// Délai choisi dans une liste (« 2 h ▾ »).
class DelayBox extends StatelessWidget {
  const DelayBox({super.key, required this.value, this.onTap});

  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: 'Délai : $value',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        builder: (context, _) => Container(
          height: AppDimens.delayBoxHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space12),
          decoration: AppShapes.box(
            color: p.surface,
            radius: AppDimens.radiusSm,
            borderColor: p.line,
            borderWidth: AppDimens.border,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value, style: context.text.delayValue),
              const SizedBox(width: AppDimens.space8),
              AppIcon(AppIcons.chevronDown, color: p.ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// Carte d'un réglage de délai : couleur, libellé, précision, délai.
class LevelCard extends StatelessWidget {
  const LevelCard({
    super.key,
    required this.title,
    required this.delay,
    this.subtitle,
    this.swatch,
  });

  final String title;
  final String? subtitle;
  final String delay;
  final Widget? swatch;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      decoration: AppShapes.box(
        color: p.surface,
        radius: AppDimens.radiusMd,
        borderColor: p.line,
        borderWidth: AppDimens.border,
      ),
      child: Row(
        children: [
          if (swatch != null) ...[
            swatch!,
            const SizedBox(width: AppDimens.space12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.item),
                if (subtitle != null) Text(subtitle!, style: t.subtitle),
              ],
            ),
          ),
          const SizedBox(width: AppDimens.space12),
          DelayBox(value: delay, onTap: () {}),
        ],
      ),
    );
  }
}

/// Niveaux de priorité, rappel des examens urgents ; [compact] : sans
/// introduction ni « Ajouter un niveau » (tablette).
class AlarmLevels extends StatelessWidget {
  const AlarmLevels({super.key, required this.data, this.compact = false});

  final SettingsData data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const inset = EdgeInsets.symmetric(horizontal: AppDimens.space16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact)
          const SectionHeader(
            title: 'Priorités et alarmes',
            padding: EdgeInsets.fromLTRB(
              AppDimens.space16,
              AppDimens.space20,
              AppDimens.space16,
              AppDimens.space8,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space16,
              AppDimens.space16,
              AppDimens.space16,
              AppDimens.space16,
            ),
            child: Text(data.levelsIntro, style: context.text.subtitle),
          ),
        for (final (i, l) in data.levels.indexed) ...[
          if (i > 0) const SizedBox(height: AppDimens.space8),
          Padding(
            padding: inset,
            child: LevelCard(
              title: l.label,
              subtitle: 'Alarme si non vu depuis',
              delay: l.delay,
              swatch: ToneSwatch(tone: l.tone),
            ),
          ),
        ],
        const SectionHeader(title: 'Examen urgent'),
        Padding(
          padding: inset,
          child: LevelCard(
            title: 'Rappeler le labo toutes les',
            subtitle: compact ? null : "tant que l'examen n'est pas reçu",
            delay: data.labReminder,
          ),
        ),
        if (!compact) const AddLink(label: 'Ajouter un niveau'),
      ],
    );
  }
}
