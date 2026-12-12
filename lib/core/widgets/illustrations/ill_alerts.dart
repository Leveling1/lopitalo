import 'package:flutter/widgets.dart';

import '../../animations/loop/keyframes.dart';
import '../../animations/loop/loop_clock.dart';
import '../../animations/loop/loop_effects.dart';
import '../../animations/loop/loop_entrance.dart';
import '../../enums/enums.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import 'ill_parts.dart';

/// Illustration « Aucune urgence oubliée » : la cloche sonne, les deux
/// alertes descendent, le temps d'attente de l'examen avance. Données
/// fictives.
class AlertsIllustration extends StatelessWidget {
  const AlertsIllustration({super.key, this.scale = 1, this.halo = true});

  final double scale;
  final bool halo;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return IllustrationScene(
      scale: scale,
      halo: halo,
      children: [
        const _Ripple(delay: 0),
        const _Ripple(delay: 1.2),
        Positioned(
          left: AppDimens.illBellLeft,
          top: AppDimens.illBellTop,
          child: Container(
            width: AppDimens.illBellSize,
            height: AppDimens.illBellSize,
            decoration: BoxDecoration(color: p.brand, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: LoopBuilder(
              period: 6,
              child: AppIcon(
                AppIcons.bell,
                size: AppDimens.illBellIcon,
                color: p.onDark,
              ),
              builder: (context, phase, child) => Transform.rotate(
                angle: bellSwing.at(phase),
                alignment: const Alignment(0, -0.8),
                child: child,
              ),
            ),
          ),
        ),
        _Notice(
          top: AppDimens.illAlertTop1,
          delay: 0.4,
          icon: AppIcons.alert,
          time: '14:05',
          title: 'Lit A3 · non vu 4 h 10',
          detail: Row(
            children: [
              const IllPriority('Prioritaire', PriorityTone.urgent),
              const SizedBox(width: AppDimens.space6),
              Text('Mbala Kevin', style: t.illText),
            ],
          ),
        ),
        _Notice(
          top: AppDimens.illAlertTop2,
          delay: 1.1,
          icon: AppIcons.lab,
          time: '13:25',
          title: 'Hémogramme urgent',
          detail: Row(
            children: [
              Text('En attente depuis ', style: t.illText),
              const _Counter(),
              Text(
                ' min',
                style: t.illMono.copyWith(
                  color: p.urgent,
                  fontWeight: t.illBed.fontWeight,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: AppDimens.illSkeletonInset,
          right: AppDimens.illSkeletonInset,
          top: AppDimens.illSkeletonTop,
          height: AppDimens.illSkeletonHeight,
          child: const LoopEntrance(
            kind: LoopEntranceKind.drop,
            delay: 1.8,
            child: Opacity(opacity: 0.55, child: _SkeletonRow()),
          ),
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.top,
    required this.delay,
    required this.icon,
    required this.time,
    required this.title,
    required this.detail,
  });

  final double top;
  final double delay;
  final AppIcons icon;
  final String time;
  final String title;
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Positioned(
      left: AppDimens.illAlertInset,
      right: AppDimens.illAlertInset,
      top: top,
      child: LoopEntrance(
        kind: LoopEntranceKind.drop,
        delay: delay,
        child: IllCard(
          height: AppDimens.illNoticeHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space12),
          child: Row(
            children: [
              IllIconBox(icon, alert: true),
              const SizedBox(width: AppDimens.space10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.illTitleSmall),
                    const SizedBox(height: AppDimens.space4),
                    detail,
                  ],
                ),
              ),
              const SizedBox(width: AppDimens.space10),
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: AppDimens.space14),
                  child: Text(
                    time,
                    style: t.illMono.copyWith(fontSize: t.illText.fontSize),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Minutes d'attente qui avancent : 40, 41, 42.
class _Counter extends StatelessWidget {
  const _Counter();

  static const _steps = [(0.45, '40'), (0.80, '41'), (1.0, '42')];

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return LoopBuilder(
      period: 6,
      builder: (context, phase, _) {
        final value = _steps.firstWhere((s) => phase < s.$1).$2;
        return Text(
          value,
          style: t.illMono.copyWith(
            color: p.urgent,
            fontWeight: t.illBed.fontWeight,
          ),
        );
      },
    );
  }
}

/// Onde qui part de la cloche.
class _Ripple extends StatelessWidget {
  const _Ripple({required this.delay});

  final double delay;

  static const _opacity = Keyframes([(0, 0.7), (1, 0)], curve: Curves.ease);
  static const _scale = Keyframes([
    (0, 1),
    (1, AppDimens.illRippleScale),
  ], curve: Curves.ease);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Positioned(
      left: AppDimens.illBellLeft,
      top: AppDimens.illBellTop,
      child: LoopBuilder(
        period: 2.4,
        delay: delay,
        builder: (context, phase, _) => Opacity(
          opacity: LoopClock.isStill(context) || (delay > 0 && phase == 0)
              ? 0
              : _opacity.at(phase),
          child: Transform.scale(
            scale: _scale.at(phase),
            child: Container(
              width: AppDimens.illBellSize,
              height: AppDimens.illBellSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: p.brand,
                  width: AppDimens.borderStrong,
                  strokeAlign: BorderSide.strokeAlignInside,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne grise d'une alerte en cours de chargement.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    final c = context.palette.skeleton;
    return IllGhostBox(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.space12),
        child: Row(
          children: [
            Container(
              width: AppDimens.illSkeletonIcon,
              height: AppDimens.illSkeletonIcon,
              decoration: AppShapes.box(
                color: c,
                radius: AppDimens.illSkeletonRadius,
              ),
            ),
            const SizedBox(width: AppDimens.space10),
            Expanded(child: _bar(c)),
            const SizedBox(width: AppDimens.space10),
            SizedBox(width: AppDimens.illSkeletonEnd, child: _bar(c)),
          ],
        ),
      ),
    );
  }

  Widget _bar(Color c) => Container(
    height: AppDimens.illSkeletonBar,
    decoration: BoxDecoration(
      color: c,
      borderRadius: BorderRadius.circular(AppDimens.illSkeletonBar / 2),
    ),
  );
}
