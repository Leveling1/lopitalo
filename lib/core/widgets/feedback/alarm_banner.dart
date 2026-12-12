import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Ton d'un bandeau d'alarme.
enum AlarmTone {
  /// Bleu marine, texte blanc : l'alarme qui demande d'agir.
  strong,

  /// Rose clair : rappel d'une alarme dans une fiche.
  soft,

  /// Jaune clair : en attente (compte à activer).
  watch,
}

/// Bandeau d'alarme : ce qui se passe, pour qui, depuis quand.
class AlarmBanner extends StatelessWidget {
  const AlarmBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.tone = AlarmTone.soft,
    this.onTap,
  });

  final String title;
  final String? subtitle;

  /// Icône simple à gauche ; ou bien [leading] pour un avatar.
  final AppIcons? icon;
  final Widget? leading;
  final Widget? trailing;
  final AlarmTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final (bg, fg, fg2) = switch (tone) {
      AlarmTone.strong => (p.alarm, p.onDark, p.onDarkMuted),
      AlarmTone.soft => (p.urgentTint, p.ink, p.inkSecondary),
      AlarmTone.watch => (p.watchTint, p.ink, p.inkSecondary),
    };
    return Pressable(
      onTap: onTap,
      builder: (context, _) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space16,
          vertical: AppDimens.space14,
        ),
        decoration: AppShapes.box(color: bg),
        child: IconTheme(
          data: IconThemeData(color: fg),
          child: Row(
            children: [
              ?leading,
              if (icon != null) AppIcon(icon!, color: fg),
              if (leading != null || icon != null)
                const SizedBox(width: AppDimens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.item.copyWith(color: fg)),
                    if (subtitle != null)
                      Text(subtitle!, style: t.subtitle.copyWith(color: fg2)),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppDimens.space12),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
