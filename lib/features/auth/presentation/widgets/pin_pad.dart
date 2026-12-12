import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/animations/app_motion.dart';
import 'package:lopitalo/core/animations/press/pressable.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';

/// Points du code PIN : un carré par chiffre, plein quand il est saisi.
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.length, required this.filled});

  final int length;
  final int filled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: '$filled chiffres saisis sur $length',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < length; i++) ...[
            if (i > 0) const SizedBox(width: AppDimens.space16),
            AnimatedContainer(
              duration: AppMotion.press,
              width: AppDimens.pinDot,
              height: AppDimens.pinDot,
              decoration: AppShapes.box(
                color: i < filled ? p.ink : p.transparent,
                radius: AppDimens.radiusSm,
                borderColor: p.ink,
                borderWidth: AppDimens.borderStrong,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Clavier du code PIN : chiffres, empreinte, effacer.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.onDigit,
    required this.onErase,
    this.onFingerprint,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onErase;
  final VoidCallback? onFingerprint;

  @override
  Widget build(BuildContext context) {
    final keys = <Widget>[
      for (final d in '123456789'.split(''))
        _Key(label: d, onTap: () => onDigit(d)),
      _Key(
        icon: AppIcons.fingerprint,
        semanticLabel: 'Empreinte',
        plain: true,
        onTap: onFingerprint ?? () {},
      ),
      _Key(label: '0', onTap: () => onDigit('0')),
      _Key(
        icon: AppIcons.close,
        semanticLabel: 'Effacer',
        plain: true,
        onTap: onErase,
      ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < 4; r++) ...[
          if (r > 0) const SizedBox(height: AppDimens.keypadGapV),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var c = 0; c < 3; c++) ...[
                if (c > 0) const SizedBox(width: AppDimens.keypadGapH),
                keys[r * 3 + c],
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    this.label,
    this.icon,
    this.semanticLabel,
    this.plain = false,
    required this.onTap,
  });

  final String? label;
  final AppIcons? icon;
  final String? semanticLabel;

  /// Sans fond ni contour (empreinte, effacer).
  final bool plain;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel ?? label,
      builder: (context, pressed) => Container(
        width: AppDimens.keypadKey,
        height: AppDimens.keypadKey,
        decoration: AppShapes.box(
          color: pressed ? p.surfaceTint : (plain ? p.transparent : p.surface),
          radius: AppDimens.radiusLg,
          borderColor: plain ? null : p.line,
        ),
        alignment: Alignment.center,
        child: icon != null
            ? AppIcon(icon!, color: p.ink)
            : Text(label!, style: context.text.keypad),
      ),
    );
  }
}
