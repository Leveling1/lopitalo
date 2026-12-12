import 'package:flutter/widgets.dart';

import '../../animations/app_motion.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_button.dart';
import '../data/icon_box.dart';
import '../icons/app_icon.dart';

/// Alarme « non vu » : bandeau bleu marine affiché par-dessus l'écran en
/// cours, avec l'action directe.
class HeadsUpAlarm extends StatelessWidget {
  const HeadsUpAlarm({
    super.key,
    required this.title,
    required this.detail,
    required this.onSeen,
    required this.onLater,
  });

  final String title;
  final String detail;
  final VoidCallback onSeen;
  final VoidCallback onLater;

  /// Affiche le bandeau en haut de l'écran ; il se retire après une action.
  static void show(
    BuildContext context, {
    required String title,
    required String detail,
  }) {
    late final OverlayEntry entry;
    void close() => entry.remove();
    entry = OverlayEntry(
      builder: (context) => Positioned(
        left: AppDimens.headsUpInset,
        right: AppDimens.headsUpInset,
        top: MediaQuery.paddingOf(context).top + AppDimens.headsUpTop,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppMotion.standard,
          curve: AppMotion.emphasized,
          builder: (context, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
              offset: Offset(0, (1 - v) * -AppDimens.space24),
              child: child,
            ),
          ),
          child: HeadsUpAlarm(
            title: title,
            detail: detail,
            onSeen: close,
            onLater: close,
          ),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space16,
          vertical: AppDimens.space14,
        ),
        decoration: AppShapes.box(color: p.alarm, radius: AppDimens.radiusLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const IconBox(
                  AppIcons.bell,
                  size: AppDimens.avatar,
                  tone: IconBoxTone.urgent,
                ),
                const SizedBox(width: AppDimens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.item.copyWith(color: p.onDark)),
                      Text(
                        detail,
                        style: t.subtitle.copyWith(color: p.onDarkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.space12),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Marquer « vu »',
                    size: AppButtonSize.small,
                    onPressed: onSeen,
                  ),
                ),
                const SizedBox(width: AppDimens.space12),
                Expanded(
                  child: AppButton(
                    label: 'Plus tard',
                    size: AppButtonSize.small,
                    style: AppButtonStyle.ghostOnDark,
                    onPressed: onLater,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
