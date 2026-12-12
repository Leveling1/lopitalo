import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';

/// Cadre de visée : quatre coins blancs arrondis.
class Viewfinder extends StatelessWidget {
  const Viewfinder({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(AppDimens.viewfinder),
    painter: _CornersPainter(context.palette.onDark),
  );
}

class _CornersPainter extends CustomPainter {
  const _CornersPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const w = AppDimens.viewfinderStroke;
    const len = AppDimens.viewfinderCorner - w / 2;
    const r = AppDimens.viewfinderRadius - w / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    // Coin haut-gauche, puis symétries pour les trois autres.
    final corner = Path()
      ..moveTo(w / 2, len)
      ..lineTo(w / 2, r)
      ..cubicTo(w / 2, w / 2 + r * 0.25, w / 2 + r * 0.25, w / 2, r, w / 2)
      ..lineTo(len, w / 2);
    for (final (sx, sy) in const [
      (1.0, 1.0),
      (-1.0, 1.0),
      (1.0, -1.0),
      (-1.0, -1.0),
    ]) {
      final m = Matrix4.identity()
        ..translateByDouble(
          sx > 0 ? 0 : size.width,
          sy > 0 ? 0 : size.height,
          0,
          1,
        )
        ..scaleByDouble(sx, sy, 1, 1);
      canvas.drawPath(corner.transform(m.storage), paint);
    }
  }

  @override
  bool shouldRepaint(_CornersPainter old) => old.color != color;
}
