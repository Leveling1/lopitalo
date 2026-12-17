import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/animations/app_motion.dart';
import 'package:lopitalo/core/animations/loop/loop_clock.dart';
import 'package:lopitalo/core/animations/loop/loop_effects.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/settings/domain/entities/security_advice.dart';

/// Petite animation qui montre une protection. Elle n'apporte rien de plus
/// que le texte : les lecteurs d'écran l'ignorent.
class SecurityDemoView extends StatelessWidget {
  const SecurityDemoView(this.demo, {super.key});

  final SecurityDemo demo;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: LoopClock(
        stillAt: const Duration(milliseconds: 4800),
        child: Container(
          height: AppDimens.securityDemoHeight,
          alignment: Alignment.center,
          decoration: AppShapes.box(
            color: context.palette.surface,
            radius: AppDimens.radiusMd,
          ),
          child: LoopBuilder(
            period: AppMotion.loop.inSeconds.toDouble(),
            builder: (context, phase, _) => switch (demo) {
              SecurityDemo.wrongPassword => _WrongPassword(phase),
              SecurityDemo.screenshot => _Screenshot(phase),
              SecurityDemo.offline => _Offline(phase),
              SecurityDemo.none => const SizedBox.shrink(),
            },
          ),
        ),
      ),
    ),
  );
}

/// Les essais se remplissent un par un, puis le cadenas se ferme.
class _WrongPassword extends StatelessWidget {
  const _WrongPassword(this.phase);

  final double phase;

  static const _attempts = 5;
  static const _filledAt = 0.6;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final wrong = (phase / _filledAt * _attempts).floor().clamp(0, _attempts);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _attempts; i++)
          Padding(
            padding: const EdgeInsets.only(right: AppDimens.space8),
            child: AnimatedContainer(
              duration: AppMotion.standard,
              width: AppDimens.space12,
              height: AppDimens.space12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < wrong ? p.urgent : p.line,
              ),
            ),
          ),
        const SizedBox(width: AppDimens.space8),
        _DemoIcon(AppIcons.lock, active: wrong == _attempts, alert: true),
      ],
    );
  }
}

/// Un dossier à l'écran devient vide au moment de la capture.
class _Screenshot extends StatelessWidget {
  const _Screenshot(this.phase);

  final double phase;

  static const _captureAt = 0.4;
  static const _lines = 3;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hidden = phase >= _captureAt;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedContainer(
          duration: AppMotion.standard,
          width: AppDimens.securityDemoScreenWidth,
          height: AppDimens.securityDemoScreenHeight,
          padding: const EdgeInsets.all(AppDimens.space8),
          decoration: AppShapes.box(
            color: hidden ? p.ink : p.surfaceTint,
            radius: AppDimens.radiusSm,
          ),
          child: AnimatedOpacity(
            duration: AppMotion.standard,
            opacity: hidden ? 0 : 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < _lines; i++)
                  Container(
                    height: AppDimens.space4,
                    decoration: AppShapes.box(
                      color: p.brand,
                      radius: AppDimens.space2,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppDimens.space16),
        _DemoIcon(AppIcons.eyeOff, active: hidden),
      ],
    );
  }
}

/// Le réseau manque, la note attend sur le téléphone, puis elle part.
class _Offline extends StatelessWidget {
  const _Offline(this.phase);

  final double phase;

  static const _onlineAt = 0.45;
  static const _sentAt = 0.75;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final online = phase >= _onlineAt;
    final sent = ((phase - _onlineAt) / (_sentAt - _onlineAt)).clamp(0.0, 1.0);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _DemoIcon(AppIcons.phone, active: true),
        SizedBox(
          width: AppDimens.securityDemoTravel,
          height: AppDimens.securityDemoIconBox,
          child: Align(
            alignment: Alignment(
              -1 + 2 * AppMotion.emphasized.transform(sent),
              0,
            ),
            child: AppIcon(
              AppIcons.document,
              size: AppDimens.iconMd,
              color: p.link,
            ),
          ),
        ),
        _DemoIcon(
          online ? AppIcons.cloud : AppIcons.wifiOff,
          active: online,
          alert: !online,
        ),
      ],
    );
  }
}

class _DemoIcon extends StatelessWidget {
  const _DemoIcon(this.icon, {required this.active, this.alert = false});

  final AppIcons icon;
  final bool active;
  final bool alert;

  static const _idleScale = 0.85;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (background, foreground) = switch ((active, alert)) {
      (false, _) => (p.surfaceTint, p.inkSecondary),
      (true, true) => (p.urgentTint, p.urgent),
      (true, false) => (p.brand, p.onDark),
    };
    return AnimatedScale(
      duration: AppMotion.standard,
      curve: AppMotion.overshoot,
      scale: active ? 1 : _idleScale,
      child: AnimatedContainer(
        duration: AppMotion.standard,
        width: AppDimens.securityDemoIconBox,
        height: AppDimens.securityDemoIconBox,
        alignment: Alignment.center,
        decoration: AppShapes.box(
          color: background,
          radius: AppDimens.radiusSm,
        ),
        child: AppIcon(icon, size: AppDimens.icon, color: foreground),
      ),
    );
  }
}
