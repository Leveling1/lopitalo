import 'package:flutter/widgets.dart';

import '../../animations/loop/keyframes.dart';
import '../../animations/loop/loop_clock.dart';
import '../../animations/loop/loop_effects.dart';
import '../../animations/loop/loop_entrance.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import 'ill_parts.dart';

/// Illustration « Vos informations sont protégées » : un bouclier qui
/// respire, des ondes autour, puis trois protections qui arrivent.
class SecurityIllustration extends StatelessWidget {
  const SecurityIllustration({super.key, this.scale = 1, this.halo = true});

  final double scale;
  final bool halo;

  static const _breath = Keyframes([
    (0, 1),
    (0.5, 1.06),
    (1, 1),
  ], curve: Curves.easeInOut);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return IllustrationScene(
      scale: scale,
      halo: halo,
      children: [
        const _Wave(delay: 0),
        const _Wave(delay: 1.2),
        Positioned(
          left: AppDimens.illBellLeft,
          top: AppDimens.illBellTop,
          child: LoopBuilder(
            period: 2.4,
            builder: (context, phase, child) =>
                Transform.scale(scale: _breath.at(phase), child: child),
            child: Container(
              width: AppDimens.illBellSize,
              height: AppDimens.illBellSize,
              decoration: BoxDecoration(color: p.brand, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: AppIcon(
                AppIcons.shield,
                size: AppDimens.illBellIcon,
                color: p.onDark,
              ),
            ),
          ),
        ),
        const _Protection(
          index: 0,
          icon: AppIcons.user,
          title: 'Un compte à votre nom',
          detail: 'Un téléphone, une personne',
        ),
        const _Protection(
          index: 1,
          icon: AppIcons.eyeOff,
          title: 'Écran à l’abri',
          detail: 'Pas de capture d’écran',
        ),
        const _Protection(
          index: 2,
          icon: AppIcons.history,
          title: 'Actions enregistrées',
          detail: 'Qui, quoi et quand',
        ),
      ],
    );
  }
}

class _Protection extends StatelessWidget {
  const _Protection({
    required this.index,
    required this.icon,
    required this.title,
    required this.detail,
  });

  final int index;
  final AppIcons icon;
  final String title;
  final String detail;

  static const _firstDelay = 0.3;
  static const _step = 0.5;

  @override
  Widget build(BuildContext context) => Positioned(
    left: AppDimens.illPatientCardInset,
    right: AppDimens.illPatientCardInset,
    top:
        AppDimens.illSecurityTop +
        index * (AppDimens.illSecurityRow + AppDimens.space8),
    child: LoopEntrance(
      kind: LoopEntranceKind.rise,
      delay: _firstDelay + index * _step,
      child: IllCard(
        height: AppDimens.illSecurityRow,
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.space12),
        child: Row(
          children: [
            IllIconBox(icon),
            const SizedBox(width: AppDimens.space10),
            Expanded(
              child: IllTitle(title: title, subtitle: detail),
            ),
            LoopEntrance(
              kind: LoopEntranceKind.pop,
              delay: _firstDelay + _step + index * _step,
              child: AppIcon(
                AppIcons.checkCircle,
                size: AppDimens.illDoneCheck,
                color: context.palette.statusActive,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Onde qui part du bouclier.
class _Wave extends StatelessWidget {
  const _Wave({required this.delay});

  final double delay;

  static const _opacity = Keyframes([(0, 0.7), (1, 0)], curve: Curves.ease);
  static const _scale = Keyframes([
    (0, 1),
    (1, AppDimens.illRippleScale),
  ], curve: Curves.ease);

  @override
  Widget build(BuildContext context) => Positioned(
    left: AppDimens.illBellLeft,
    top: AppDimens.illBellTop,
    child: LoopBuilder(
      period: 2.4,
      delay: delay,
      child: Container(
        width: AppDimens.illBellSize,
        height: AppDimens.illBellSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: context.palette.brand,
            width: AppDimens.borderStrong,
          ),
        ),
      ),
      builder: (context, phase, child) => Opacity(
        opacity: LoopClock.isStill(context) || (delay > 0 && phase == 0)
            ? 0
            : _opacity.at(phase),
        child: Transform.scale(scale: _scale.at(phase), child: child),
      ),
    ),
  );
}
