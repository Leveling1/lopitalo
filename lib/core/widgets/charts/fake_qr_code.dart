import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// QR code fictif : motif décoratif avec les trois repères de coin.
///
/// Il ne se lit pas. À remplacer par un vrai QR code quand le partage entre
/// appareils sera branché.
class FakeQrCode extends StatelessWidget {
  const FakeQrCode({super.key, required this.size, this.seed = 7});

  final double size;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'QR code',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _QrPainter(seed: seed, dark: p.ink, light: p.surface),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter({required this.seed, required this.dark, required this.light});

  final int seed;
  final Color dark;
  final Color light;

  // Part des modules foncés dans le motif.
  static const _density = 0.48;

  // Léger recouvrement entre modules, pour éviter des fentes claires.
  static const _overlap = 0.3;

  @override
  void paint(Canvas canvas, Size size) {
    final n = AppDimens.qrModules.toInt();
    final f = AppDimens.qrFinder.toInt();
    final c = size.width / n;
    final rnd = math.Random(seed);
    final darkPaint = Paint()..color = dark;
    canvas.drawRect(Offset.zero & size, Paint()..color = light);
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final corner =
            (i <= f && j <= f) ||
            (i <= f && j >= n - f - 1) ||
            (i >= n - f - 1 && j <= f);
        final on = rnd.nextDouble() < _density;
        if (corner || !on) continue;
        canvas.drawRect(
          Rect.fromLTWH(i * c, j * c, c + _overlap, c + _overlap),
          darkPaint,
        );
      }
    }
    for (final o in [(0, 0), (n - f, 0), (0, n - f)]) {
      _finder(canvas, o.$1 * c, o.$2 * c, c, darkPaint);
    }
  }

  void _finder(Canvas canvas, double x, double y, double c, Paint darkPaint) {
    final f = AppDimens.qrFinder;
    canvas.drawRect(Rect.fromLTWH(x, y, f * c, f * c), darkPaint);
    canvas.drawRect(
      Rect.fromLTWH(x + c, y + c, (f - 2) * c, (f - 2) * c),
      Paint()..color = light,
    );
    canvas.drawRect(
      Rect.fromLTWH(x + 2 * c, y + 2 * c, (f - 4) * c, (f - 4) * c),
      darkPaint,
    );
  }

  @override
  bool shouldRepaint(_QrPainter old) =>
      old.seed != seed || old.dark != dark || old.light != light;
}
