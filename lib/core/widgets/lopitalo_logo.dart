import 'package:flutter/material.dart';

import '../themes/app_colors.dart';

/// Variantes du monogramme Lo (voir DESIGN.md et assets/logo/).
enum LopitaloLogoVariant {
  /// Icône complète : carré bleu ciel arrondi, L blanc, rond orange.
  /// À utiliser sur fond clair.
  icon,

  /// Glyphe seul, L bleu ciel : sur fond bleu marine ou sombre.
  onDark,

  /// Glyphe seul, L blanc : sur fond bleu ciel (barre d'app).
  onSky,
}

/// Monogramme Lo, dessiné en vectoriel (net à toutes les tailles, sans asset).
class LopitaloLogo extends StatelessWidget {
  const LopitaloLogo({
    super.key,
    this.size = 48,
    this.variant = LopitaloLogoVariant.icon,
    this.semanticLabel = 'Lopitalo',
  });

  final double size;
  final LopitaloLogoVariant variant;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _LopitaloLogoPainter(variant),
      ),
    );
  }
}

/// Logo + nom « lopitalo » côte à côte.
class LopitaloWordmark extends StatelessWidget {
  const LopitaloWordmark({
    super.key,
    this.logoSize = 48,
    this.onDark = false,
  });

  final double logoSize;

  /// Sur fond bleu marine : nom en blanc, glyphe bleu ciel.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontSize: logoSize * 0.6,
          color: onDark ? AppColors.white : AppColors.navy,
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LopitaloLogo(
          size: logoSize,
          variant: onDark ? LopitaloLogoVariant.onDark : LopitaloLogoVariant.icon,
          semanticLabel: '',
        ),
        SizedBox(width: logoSize * 0.25),
        Text('lopitalo', style: style),
      ],
    );
  }
}

class _LopitaloLogoPainter extends CustomPainter {
  _LopitaloLogoPainter(this.variant);

  final LopitaloLogoVariant variant;

  // Géométrie dans un carré de 120 unités, identique à assets/logo/lopitalo-icon.svg.
  static final Path _l = Path()
    ..moveTo(30, 24)
    ..lineTo(52, 24)
    ..lineTo(52, 68)
    ..lineTo(96, 68)
    ..lineTo(96, 90)
    ..lineTo(48, 90)
    ..arcToPoint(const Offset(30, 72), radius: const Radius.circular(18))
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final Color lColor;
    if (variant == LopitaloLogoVariant.icon) {
      canvas.scale(size.width / 120);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 120, 120),
          const Radius.circular(26),
        ),
        Paint()..color = AppColors.sky,
      );
      lColor = AppColors.white;
    } else {
      // Cadre serré autour du glyphe (x 26–100, y 20–94).
      canvas.scale(size.width / 74);
      canvas.translate(-26, -20);
      lColor = variant == LopitaloLogoVariant.onDark ? AppColors.sky : AppColors.white;
    }
    canvas.drawPath(_l, Paint()..color = lColor);
    canvas.drawCircle(const Offset(76, 44), 16, Paint()..color = AppColors.orange);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LopitaloLogoPainter oldDelegate) => oldDelegate.variant != variant;
}
