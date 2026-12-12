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

/// Illustration « Même sans réseau » : une donnée part du téléphone vers la
/// tablette, puis une autre revient ; la ligne reçue s'allume.
class OfflineIllustration extends StatelessWidget {
  const OfflineIllustration({super.key, this.scale = 1, this.halo = true});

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
        Positioned(
          left: AppDimens.illOfflineLeft,
          top: AppDimens.illOfflineTop,
          child: IllCard(
            height: AppDimens.illOfflineHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.illCardPadding,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.wifiOff,
                  size: AppDimens.illOfflineIcon,
                  color: p.ink,
                ),
                const SizedBox(width: AppDimens.space6),
                Text('Hors ligne', style: t.illLabel),
              ],
            ),
          ),
        ),
        const _MiniPhone(
          left: AppDimens.illPhoneLeft1,
          rows: [
            PriorityTone.urgent,
            PriorityTone.standard,
            PriorityTone.watch,
            PriorityTone.standard,
          ],
          newTone: PriorityTone.standard,
          newDelay: 4.6,
        ),
        const _MiniPhone(
          left: AppDimens.illPhoneLeft2,
          rows: [
            PriorityTone.standard,
            PriorityTone.urgent,
            PriorityTone.standard,
          ],
          newTone: PriorityTone.watch,
          newDelay: 2,
        ),
        Positioned(
          left: AppDimens.illLinkLeft,
          top: AppDimens.illLinkTop,
          width: AppDimens.illLinkWidth,
          height: AppDimens.borderStrong,
          child: CustomPaint(painter: _DashPainter(p.lineDashed)),
        ),
        _Packet(
          left: AppDimens.illPacketLeftA,
          color: p.brand,
          keys: _Packet.forward,
          travel: AppDimens.illPacketTravel,
        ),
        _Packet(
          left: AppDimens.illPacketLeftB,
          color: p.ink,
          keys: _Packet.back,
          travel: -AppDimens.illPacketTravel,
        ),
        _label(context, AppDimens.illPhoneLabelLeft1, 'Votre téléphone'),
        _label(context, AppDimens.illPhoneLabelLeft2, 'Tablette du labo'),
        Positioned(
          left: AppDimens.illDoneInset,
          right: AppDimens.illDoneInset,
          top: AppDimens.illDoneTop,
          child: LoopEntrance(
            kind: LoopEntranceKind.rise,
            delay: 2.1,
            child: IllCard(
              height: AppDimens.illDoneHeight,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.space12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: AppDimens.illDoneCheck,
                    height: AppDimens.illDoneCheck,
                    decoration: BoxDecoration(
                      color: p.brand,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: AppIcon(
                      AppIcons.check,
                      size: AppDimens.illFreeIcon,
                      color: p.onDark,
                    ),
                  ),
                  const SizedBox(width: AppDimens.space8),
                  Text('Données échangées sans réseau', style: t.illLabel),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(BuildContext context, double left, String text) => Positioned(
    left: left,
    top: AppDimens.illPhoneLabelTop,
    width: AppDimens.illPhoneLabelWidth,
    child: Text(
      text,
      style: context.text.illPhoneLabel,
      textAlign: TextAlign.center,
    ),
  );
}

class _MiniPhone extends StatelessWidget {
  const _MiniPhone({
    required this.left,
    required this.rows,
    required this.newTone,
    required this.newDelay,
  });

  final double left;
  final List<PriorityTone> rows;
  final PriorityTone newTone;
  final double newDelay;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final count = rows.length + 1;
    return Positioned(
      left: left,
      top: AppDimens.illPhoneTop,
      width: AppDimens.illPhoneWidth,
      height: AppDimens.illPhoneHeight,
      child: Container(
        decoration: AppShapes.box(
          color: p.surface,
          radius: AppDimens.radiusLg,
          borderColor: p.ink,
          borderWidth: AppDimens.borderStrong,
          shadows: AppShapes.floating(p),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppDimens.illPhonePadding,
          AppDimens.illPhonePaddingTop,
          AppDimens.illPhonePadding,
          AppDimens.illPhonePadding,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: AppDimens.illNotchLeft - AppDimens.illPhonePadding,
              top: AppDimens.illNotchTop - AppDimens.illPhonePaddingTop,
              child: Opacity(
                opacity: 0.35,
                child: Container(
                  width: AppDimens.illNotchWidth,
                  height: AppDimens.space4,
                  decoration: BoxDecoration(
                    color: p.ink,
                    borderRadius: BorderRadius.circular(AppDimens.space2),
                  ),
                ),
              ),
            ),
            Column(
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) const SizedBox(height: AppDimens.illPhoneGap),
                  Flexible(
                    child: i < rows.length
                        ? _MiniRow(tone: rows[i])
                        : _FlashRow(tone: newTone, delay: newDelay),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniRow extends StatelessWidget {
  const _MiniRow({required this.tone, this.background});

  final PriorityTone tone;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dot = switch (tone) {
      PriorityTone.standard => p.priorityStandard,
      PriorityTone.watch => p.priorityWatch,
      PriorityTone.urgent => p.priorityUrgent,
    };
    return Container(
      height: AppDimens.illRowHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space6),
      decoration: AppShapes.box(
        color: background ?? p.miniRow,
        radius: AppDimens.illRowRadius,
      ),
      child: Row(
        children: [
          Container(
            width: AppDimens.illRowDot,
            height: AppDimens.illRowDot,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppDimens.space5),
          Expanded(
            child: Container(
              height: AppDimens.illRowBar,
              decoration: BoxDecoration(
                color: p.miniRowBar,
                borderRadius: BorderRadius.circular(AppDimens.space3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne reçue : elle apparaît en bleu clair, puis reprend sa couleur.
class _FlashRow extends StatelessWidget {
  const _FlashRow({required this.tone, required this.delay});

  final PriorityTone tone;
  final double delay;

  static const _opacity = Keyframes([
    (0, 0),
    (0.02, 0),
    (0.06, 1),
    (0.84, 1),
    (0.92, 0),
    (1, 0),
  ], curve: Curves.ease);
  static const _scale = Keyframes([
    (0, 0.9),
    (0.02, 0.9),
    (0.06, 1),
    (1, 1),
  ], curve: Curves.ease);
  static const _flash = Keyframes([
    (0, 0),
    (0.02, 0),
    (0.06, 1),
    (0.30, 0),
    (1, 0),
  ], curve: Curves.ease);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LoopBuilder(
      period: 6,
      delay: delay,
      builder: (context, phase, _) => Opacity(
        opacity: _opacity.at(phase).clamp(0.0, 1.0),
        child: Transform.scale(
          scale: _scale.at(phase),
          child: _MiniRow(
            tone: tone,
            background: Color.lerp(
              p.miniRow,
              p.miniRowFlash,
              _flash.at(phase).clamp(0.0, 1.0),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paquet de données qui passe d'un appareil à l'autre.
class _Packet extends StatelessWidget {
  const _Packet({
    required this.left,
    required this.color,
    required this.keys,
    required this.travel,
  });

  final double left;
  final Color color;
  final (Keyframes, Keyframes) keys;
  final double travel;

  /// Aller (téléphone → tablette) : opacité, avancement.
  static const forward = (
    Keyframes([
      (0, 0),
      (0.06, 1),
      (0.34, 1),
      (0.40, 0),
      (1, 0),
    ], curve: Curves.ease),
    Keyframes([(0, 0), (0.06, 0), (0.34, 1), (1, 1)], curve: Curves.ease),
  );

  /// Retour (tablette → téléphone).
  static const back = (
    Keyframes([
      (0, 0),
      (0.44, 0),
      (0.50, 1),
      (0.78, 1),
      (0.84, 0),
      (1, 0),
    ], curve: Curves.ease),
    Keyframes([(0, 0), (0.50, 0), (0.78, 1), (1, 1)], curve: Curves.ease),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Positioned(
      left: left,
      top: AppDimens.illPacketTop,
      child: LoopBuilder(
        period: 6,
        child: Container(
          width: AppDimens.illPacketSize,
          height: AppDimens.illPacketSize,
          decoration: AppShapes.box(
            color: color,
            radius: AppDimens.illPacketRadius,
          ),
          alignment: Alignment.center,
          child: AppIcon(
            AppIcons.handover,
            size: AppDimens.iconSm,
            color: p.onDark,
          ),
        ),
        builder: (context, phase, child) => Opacity(
          opacity: LoopClock.isStill(context)
              ? 0
              : keys.$1.at(phase).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(travel * keys.$2.at(phase), 0),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + AppDimens.space6).clamp(0, size.width), y),
        paint,
      );
      x += AppDimens.space6 * 2;
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
