import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import 'lopitalo_name.dart';

export 'lopitalo_name.dart';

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

/// Géométrie du monogramme Lo dans un carré de 120 unités, identique à
/// assets/logo/lopitalo-icon.svg. Partagée par le logo et l'écran de démarrage.
abstract final class LopitaloLogoGeometry {
  /// Le L, coin inférieur gauche arrondi.
  static final Path l = Path()
    ..moveTo(30, 24)
    ..lineTo(52, 24)
    ..lineTo(52, 68)
    ..lineTo(96, 68)
    ..lineTo(96, 90)
    ..lineTo(48, 90)
    ..arcToPoint(const Offset(30, 72), radius: const Radius.circular(18))
    ..close();

  /// Le rond orange.
  static const Offset dotCenter = Offset(76, 44);
  static const double dotRadius = 16;

  /// Boîte du glyphe (L + rond), sans le carré de fond.
  static const Rect glyphBounds = Rect.fromLTRB(30, 24, 96, 90);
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

/// Logo + nom « Lopitalo » côte à côte.
class LopitaloWordmark extends StatelessWidget {
  const LopitaloWordmark({super.key, this.logoSize = 48, this.onDark = false});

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
          variant: onDark
              ? LopitaloLogoVariant.onDark
              : LopitaloLogoVariant.icon,
          semanticLabel: '',
        ),
        SizedBox(width: logoSize * 0.25),
        LopitaloName(style: style),
      ],
    );
  }
}

class _LopitaloLogoPainter extends CustomPainter {
  _LopitaloLogoPainter(this.variant);

  final LopitaloLogoVariant variant;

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
      lColor = variant == LopitaloLogoVariant.onDark
          ? AppColors.sky
          : AppColors.white;
    }
    canvas.drawPath(LopitaloLogoGeometry.l, Paint()..color = lColor);
    canvas.drawCircle(
      LopitaloLogoGeometry.dotCenter,
      LopitaloLogoGeometry.dotRadius,
      Paint()..color = AppColors.orange,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LopitaloLogoPainter oldDelegate) =>
      oldDelegate.variant != variant;
}
